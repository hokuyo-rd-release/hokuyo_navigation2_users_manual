#import "utils.typ": *

= 自律走行 <sec-navigation>

本章では、作成した地図と経路を使ってロボットを自律走行させる手順を説明します。
@sec-mapping の 3D 地図、@sec-waypoint の経路、@sec-2d-map の 2D 地図がそろっていることが前提です。

#danger[
  自律走行はロボットが自分で動き出す機能です。開始前に必ず次を確認してください。
  - ロボットの進路上と周囲に人・物がないこと
  - 一時停止スイッチ（非常停止）がすぐ押せる位置にオペレータがいること
  - 初めての経路では、ロボットの横に付いて歩ける速度に設定してあること

  GUI の開始画面には確認用のチェック欄があり、
  #tsuyo[すべてにチェックを入れるまで開始ボタンは押せません]。
  これは操作ミスを防ぐための仕組みです。チェックを形式的に入れるのではなく、
  実際に目で確認してから入れてください。
]

== 走行モードの選び方 <subsec-nav-mode>

自律走行には 3 つのモードがあり、GUI の `NAVTYPE` で選びます。
まず「単一マップか、マルチマップか」を決め、単一マップの場合は「GNSS か LIO か」を決めます。

#figure(
  stable(
    columns: (auto, 1fr, 1fr),
    [*NAVTYPE*], [*どんなときに使うか*], [*自己位置の求め方*],

    [`single_map_loc`],
    [1 つの地図の中を走る。屋内、屋根の下、ビルの谷間など
     #tsuyo[GNSS が届きにくい場所]。迷ったらまずこれ],
    [3D 点群地図と現在の点群を照合して求める
     （`simple_fastlio_localization`）],

    [`single_map_gnss`],
    [1 つの地図の中を走る。#tsuyo[空が開けた屋外]で、
     RTK-GNSS が安定して受信できる場所。\
     #tsuyo[p2o の GNSS 補正モードで作った地図でのみ使えます]],
    [RSF が GNSS と LIO を自動で切り替えて出す位置を使う],

    [`multi_map`],
    [複数の地図を順番に切り替えて走る。
     広い敷地を区画ごとに分けて地図化した場合など],
    [地図ごとにシナリオファイルで `loc` / `gnss` を指定する],
  ),
  caption: [走行モードの選択],
) <tab-nav-type>

#plain[
  `loc` は「地図と見比べて自分の位置を知る」方式、
  `gnss` は「衛星で自分の位置を知る」方式です。\
  屋内では衛星の電波が届かないので `loc`、
  広い屋外では地図に特徴が少なく見比べにくいので `gnss`、と覚えておけば大きく外しません。
]

#danger[
  #tsuyo[`single_map_gnss` は、p2o の GNSS 補正モードで作った地図でしか正しく動きません。]

  GNSS モードは、地図を作ったときの#tsuyo[緯度・経度の原点]を使って、
  衛星で測った位置を地図の座標に変換します。この原点は地図ごとに
  #path[data/\<地図名\>/init_lat_lon_alt.txt] に保存されており、
  #tsuyo[GNSS 補正モードで地図を作ったときにだけ、実測値が書き込まれます]。

  @tab-nav-gnss-maps のとおり、それ以外の作り方をした地図には
  #tsuyo[仮の値（北緯 35 度・東経 135 度付近）]が入ります。
  この地図で `single_map_gnss` を実行しても#tsuyo[エラーは出ませんが]、
  ロボットは地図上のまったく違う場所にいると判断し、
  #tsuyo[意図しない方向へ走り出します。]
]

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*地図の作り方*], [*緯度・経度の原点*], [*`single_map_gnss` で使えるか*],
    [p2o ＋ GNSS 補正モード], [実測値], [#tsuyo[使えます]],
    [p2o ＋ IMU 補正モード（`gravity`）], [仮の値], [#tsuyo[使えません]],
    [`lio_raw`], [仮の値], [#tsuyo[使えません]],
  ),
  caption: [走行モードと地図の作り方の対応],
) <tab-nav-gnss-maps>

#tip[
  手元の地図が GNSS 走行に使えるかは、原点のファイルを見れば分かります。
  #tsuyo[`35.0,135.0,40.0` と表示されたら仮の値]で、GNSS 走行には使えません。

  #terminal[```bash
cat ~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2/data/<地図名>/init_lat_lon_alt.txt
```]

  #console(title: "GNSS 補正モードで作った地図の例")[```
34.73015...,135.50123...,41.2...
```]

  使えない地図で GNSS 走行したい場合は、
  #tsuyo[同じ rosbag から p2o の GNSS 補正モードで作り直してください]（@sec-mapping）。
  ただし、その rosbag に精度の良い GNSS が記録されている必要があります。
]

#note[
  モードによって必要な TF のつながり方が変わります（@subsec-tf）。
  `loc` では `map` → `odom` → `base_link`、
  `gnss` では `map` → `base_link` が必要です。
  走り出さないときは、まずここを疑ってください。
]

== 単一マップ走行の手順 <subsec-nav-single>

+ メイン画面の #btn[自律走行] をクリックします。@sub-nav-popup の画面が開きます。

+ 表示された 3 つのチェック欄を、#tsuyo[実際に確認しながら]チェックします。
  - 一時停止スイッチをオンしていること
  - オペレータが周りの安全を確認していること
  - フリースイッチをオフしていること

  #note[
    3 つすべてにチェックを入れるまで、#btn[自律走行開始] ボタンは灰色のまま押せません。
    押せない場合はチェックの入れ忘れです。
  ]

+ `NAVTYPE` のプルダウンから `single_map_gnss` または `single_map_loc` を選びます。
  初期表示は `single_map_gnss` です。屋内などでは #tsuyo[`single_map_loc` に変えるのを忘れないでください]。
  選ぶと `MAPFILE` と `WPFILE` の欄が表示されます。

+ `MAPFILE` で走行に使う地図を、`WPFILE` で経路を選びます。

  #warn[
    `MAPFILE` の一覧には、`map/` フォルダにある #tsuyo[`.yaml` ファイル]の名前だけが表示されます。
    @sec-2d-map の 2D 地図変換を行っていない地図は、ここに出てきません。
    地図が一覧に無い場合は @err-nav-no-map を参照してください。
  ]

+ #btn[自律走行開始] をクリックします。
  「自律走行が開始されました。周囲の安全に気をつけて下さい。」と表示され、
  新しいタブと複数の端末が開きます。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    [#figure(
      image("img/g_popup_nav_loc.png", width: 100%),
      caption: [単一マップ走行（`single_map_loc`）。\
                `MAPFILE` と `WPFILE` の欄が出る],
    ) <sub-nav-popup>],
    [#figure(
      image("img/g_popup_nav_multi.png", width: 100%),
      caption: [マルチマップ走行（`multi_map`）。\
                代わりに `CSVファイル` の欄が出る],
    ) <sub-nav-multi-popup>],
  ),
  caption: [`NAVTYPE` の選択によって変わる開始画面],
) <im-nav-popup>

#note[
  `NAVTYPE` を選ぶと、その下に出る欄が入れ替わります。
  #tsuyo[`multi_map` を選ぶと `MAPFILE` と `WPFILE` は消え、
  代わりに `CSVファイル` が現れます。]
  欄が見当たらない場合は `NAVTYPE` の選択を確認してください。
]

=== 開始後に内部で起きていること <subsubsec-nav-inside>

開始ボタンを押すと、次の順序で処理が進みます。
端末に流れる文字はこの順番で出てくるので、#tsuyo[どこで止まったかを見れば原因の見当がつきます]。

#v(3pt)
#fstep(1, [残っているノードを片付ける], [
  `既存のROSノードを終了します...` と表示されます。
  前回の走行のノードが残っていると衝突するため、いったんすべて終了させます。
])
#fstep(2, [初期位置を読み込む], [
  地図と一緒に保存された初期位置ファイル
  #path[data/<地図名>/init_pose.txt] を読みます。
  ファイルが無い場合は
  `警告: ... が見つかりません。デフォルトの初期位置を使用します。`
  と表示され、原点から始まります（@err-init-pose 参照）。
  初期位置は Map Viewer で設定できます（@subsec-viewer-initpose）。
])
#fstep(3, [モータドライバを起動する], [
  `モータドライバを起動します...` と表示され、専用の端末が開きます。
])
#fstep(4, [ナビゲーションシステムを起動する], [
  `ナビゲーションシステムを起動します... (マップ: ..., GNSS: ...)` と表示され、
  Nav2・自己位置推定・座標変換の各ノードが起動します。
])
#fstep(5, [経路をたどり始める], [
  `ウェイポイント追従を開始します: <経路名>.json` と表示され、
  `waypoint_manager` が Nav2 に目標地点を 1 つずつ送り始めます。ここでロボットが動き出します。\
  `gnss` モードでは、その前に#tsuyo[初期化動作]として、
  障害物を避けながらゆっくり前進します（@subsec-nav-recovery）。
])

#warn[
  ⑤ で `waypoint_manager` が異常終了した場合、
  `エラー: waypoint_managerが異常終了しました。ノードの終了後に再試行します...`
  と表示され、#tsuyo[走行関連のノードがすべて終了したことを確かめてから、自動的にやり直します]。
  これは繰り返し続くため、原因を直さない限り止まりません。
  止めたいときは @subsec-nav-stop の手順で停止してください。
]

#console(title: "自律走行開始時の端末表示（正常時の例）")[```
--- 実行パラメータ ---
mapfile: toyonaka
wayfile: toyonaka
navigation: true
use_gnss_switch: false
----------------------
既存のROSノードを終了します...
----------------------------------------------------
マップの処理を開始します: toyonaka
----------------------------------------------------
モータドライバを起動します...
モータドライバ関連ノードの起動を確認しました。
ナビゲーションシステムを起動します... (マップ: toyonaka, GNSS: false)
ウェイポイント追従を開始します: toyonaka.json
```]

続いて、Nav2 の各プログラムが別の端末で順に立ち上がり、
自律走行の端末では経路をたどるプログラム（`waypoint_manager`）が Nav2 の準備を待ちます。
#tsuyo[`Nav2 (bt_navigator) is active` と `Goal accepted` が出れば、走り出しています。]

#console(title: "起動が成功したときの端末")[```
ウェイポイント追従を開始します: toyonaka.json
[INFO] [nav2_waypoint_manager_executor]: Loaded 12 waypoints from toyonaka.json
[INFO] [nav2_waypoint_manager_executor]: Waiting for transform from map to base_link...
[INFO] [nav2_waypoint_manager_executor]: TF from map to base_link is available. Nav2 should be ready.
[INFO] [nav2_waypoint_manager_executor]: Execute mode enabled. Starting navigation...
[INFO] [nav2_waypoint_manager_executor]: Waiting for Nav2 (bt_navigator) to become active before sending goals...
[INFO] [nav2_waypoint_manager_executor]: Nav2 (bt_navigator) is active (waited 3.2 s).
[INFO] [nav2_waypoint_manager_executor]: Waiting for Nav2 action server...
[INFO] [nav2_waypoint_manager_executor]: Sending goal for waypoint 0...
[INFO] [nav2_waypoint_manager_executor]: Goal accepted. Starting custom arrival check...
```]

反対に、うまくいかないときは次のように#tsuyo[同じ内容が繰り返し表示され続けます]。
これは異常です。@err-nav2-timeout から順に確認してください。

#console(title: "Nav2 の起動に失敗して繰り返しているときの端末")[```
[INFO] [nav2_waypoint_manager_executor]: Nav2 (bt_navigator) is not active yet (unconfigured). Waiting...
[ERROR] [nav2_waypoint_manager_executor]: Nav2 (bt_navigator) did not become active within 20 s. Shutting down.
エラー: waypoint_managerが異常終了しました。ノードの終了後に再試行します...
ノードの終了を待っています...
ノードの終了を確認しました (4 秒)。2 秒待って次へ進みます。
----------------------------------------------------
マップの処理を開始します: toyonaka
----------------------------------------------------
（以下、同じ内容が繰り返される）
```]

#console(title: "waypoint_manager が異常終了して再試行しているときの端末")[```
[ERROR] [nav2_waypoint_manager_executor]: Timeout waiting for TF from map to base_link \
after 30.0 seconds. Shutting down.
エラー: waypoint_managerが異常終了しました。ノードの終了後に再試行します...
ノードの終了を待っています...
ノードの終了を確認しました (4 秒)。2 秒待って次へ進みます。
```]

#warn[
  #tsuyo[繰り返しは自動では止まりません。]
  同じ表示が 2 回以上出たら、いったん #btn[ロボット停止] を押し、
  @sec-trouble で原因を調べてから再開してください。
  放置すると、地図の読み込みとノードの起動が延々と繰り返されます。
]

== マルチマップ走行の手順 <subsec-nav-multi>

複数の地図を順番に切り替えて走行するモードです。
走る順序は、あらかじめ #tsuyo[シナリオファイル]（CSV）で定義しておきます。
シナリオファイルの書き方と編集方法は @sec-config を参照してください。

+ シナリオファイルを用意します。GUI の「ファイル管理」から作成・編集できます。
  1 行目の見出しは必ず次の形にしてください。

  #terminal[```csv
map_file,waypoint_file,nav_type,interval
```]

  #warn[
    `NAVTYPE` で `multi_map` を選んだときの `CSVファイル` の一覧には、
    #tsuyo[1 行目がこの見出しと完全に一致する CSV だけ]が表示されます。
    地図作成コンフィグ（`オプション,指定値,デフォルト値` で始まる CSV）は
    別の種類のファイルなので、ここには出てきません。
    一覧に出てこない場合は @err-nav-no-csv を参照してください。
  ]

+ メイン画面の #btn[自律走行] をクリックし、チェック欄をすべて確認してチェックします。

+ `NAVTYPE` で `multi_map` を選びます。`CSVファイル` の欄が表示されます。

+ 使うシナリオファイルを選び、#btn[自律走行開始] をクリックします。

=== マルチマップ走行の進み方 <subsubsec-nav-multi-flow>

シナリオファイルの 1 行が 1 つの地図に対応し、上から順に処理されます。

#v(3pt)
#flow("地図Aで走行", "interval 秒待つ", "ノード終了", "終了を確認", "地図Bで走行")
#v(6pt)

+ その行の地図・経路・走行モードで、単一マップ走行と同じ手順を実行します。
+ 経路を最後までたどり終えると次に進みます
  （マルチマップでは `waypoint_manager` は `--once` 付きで実行され、周回しません）。
+ シナリオファイルの `interval` で指定した秒数だけ待機します。
  端末には `次のマップまであと N 秒...` とカウントダウンが表示されます。
+ 走行関連のノードをすべて終了し、#tsuyo[終了したことを確かめてから]次の地図に移ります。
  ノードの終了には通常数秒かかります。20 秒たっても終了しないノードは強制終了します。
  終了を確かめたあと、センサとの接続を解放するために 2 秒待ちます。

#warn[
  マルチマップ走行は、#tsuyo[シナリオファイルの最後まで行くと先頭に戻り、無限に繰り返します]。
  `=== CSVファイルの最後まで処理しました。ループを再開します。 ===`
  と表示されたあと、また 1 行目から走り始めます。
  1 周で終わらせたい場合は、最後の地図を走り終えた時点で
  @subsec-nav-stop の手順で停止してください。
]

地図が切り替わる場面では、端末に次のように表示されます。
#tsuyo[カウントダウンの間はロボットが停止したままになりますが、故障ではありません。]

#console(title: "地図が切り替わるときの端末")[```
waypoint_managerが正常に完了しました。
マップ map1 の処理が完了しました。
次のマップの準備のため、ROSノードを終了します...
ノードの終了を待っています...
ノードの終了を確認しました (5 秒)。2 秒待って次へ進みます。
----------------------------------------------------
マップの処理を開始します: map2
----------------------------------------------------
次のマップまであと 10 秒...
次のマップまであと 9 秒...
次のマップまであと 8 秒...
```]

#note[
  待ち時間はシナリオファイルの `interval` 列で決まります（@subsec-ref-scenario）。
  短すぎると前の地図のノードが終了しきる前に次が起動し、
  起動失敗（@err-nav2-timeout）の原因になります。
  #tsuyo[10 秒以上を目安にしてください。]
]

== 走行中の状態確認 <subsec-nav-monitor>

自律走行中は RViz2 の画面が開き、ロボットの状態が表示されます。
画面左上に重ねて表示される文字は、#tsuyo[色そのものが状態を表しています]。
専門的な数値を読まなくても、色だけで正常・異常の見当がつきます。

#figure(
  image("img/r_nav_orbit.png", width: 96%),
  caption: [自律走行中の RViz2 画面（斜め上から見た表示）],
) <im-rviz-nav>

#figure(
  image("img/r_nav_top.png", width: 96%),
  caption: [同じ場面を真上から見た表示。2D 地図と経路の関係が分かりやすい],
) <im-rviz-nav-top>

#figure(
  stable(
    columns: (auto, 1fr),
    [*画面上の要素*], [*意味*],
    [白い背景と黒い線], [2D 地図。黒い線が壁や柱],
    [紫〜赤の帯], [コストマップ。#tsuyo[障害物の周囲に取られた余裕]。
                    ここへは進入しません],
    [水色の点], [いま見えているレーザの反射点（現在の周囲の様子）],
    [青い矢印の列], [経路（ウェイポイント）。文字は各地点の属性と許容誤差],
    [赤い矢印], [いま向かっている目標地点],
    [経路に沿った緑・赤・黄の帯], [障害物を調べる範囲。赤のときは障害物で停止中（@subsec-obs-monitor）],
    [右側の `Waypoint Start` パネル], [`wait` 地点の開始と、一時停止・再開のボタン（@subsec-nav-pause）],
    [左上の文字], [GNSS 精度と自己位置の種類（@im-overlay）],
    [左下の `Navigation 2` 欄], [Nav2 の状態、残り距離、経過時間、復帰動作の回数],
  ),
  caption: [RViz2 画面の見方],
) <tab-rviz-legend>

#tip[
  #tsuyo[`Recoveries`（復帰動作の回数）が増え続けている場合は要注意です。]
  ロボットが進めずに、その場での回転や後退を繰り返しています。
  経路が障害物に近すぎるか、2D 地図が実際と合っていません
  （@err-wp-stuck、@subsec-2dmap-tips）。
]

#figure(
  grid(
    columns: (1fr,),
    gutter: 8pt,
    [#figure(
      image("img/r_overlay_good.png", width: 92%),
      caption: [正常時。GNSS が緑、自己位置の種類が水色],
    ) <sub-overlay-good>],
    [#figure(
      image("img/r_overlay_mid.png", width: 92%),
      caption: [注意。GNSS が黄色（精度が中程度）],
    ) <sub-overlay-mid>],
    [#figure(
      image("img/r_overlay_bad.png", width: 92%),
      caption: [異常時。GNSS が赤（精度が低い）],
    ) <sub-overlay-bad>],
  ),
  caption: [画面左上に重ねて表示される状態の文字],
) <im-overlay>

#plain[
  #tsuyo[読むのは色だけで構いません。]\
  緑ならそのまま、黄色なら注意して見守る、赤なら止めて確認する、と覚えてください。
]

=== GNSS の精度表示

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*表示色*], [*表示される文字*], [*意味と対応*],
    [緑], [GNSSの精度は良好です。],
    [そのまま走行して問題ありません],

    [黄], [GNSSの精度は中程度です。],
    [`gnss` モードでは位置がふらつくことがあります。
     樹木や建物の陰を通過している間だけであれば様子を見てください],

    [赤], [GNSSの精度が低い状態です。],
    [`gnss` モードでの走行には適しません。
     この場所を走る必要がある場合は `loc` モードに切り替えてください],

    [白], [GNSSの精度: N/A],
    [GNSS のデータが届いていません。@err-no-gnss を参照してください],
  ),
  caption: [GNSS 精度の表示],
) <tab-gnss-color>

=== 自己位置の種類の表示

`Odometry Type:` に続けて、いまどの方法で自分の位置を求めているかが表示されます。

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*表示色*], [*表示*], [*意味*],
    [緑], [GNSS (switch)], [GNSS の位置を使っている],
    [水色], [LIO (switch)], [GNSS が使えないため LIO の位置に切り替えている（正常な動作）],
    [黄], [LIO (raw)], [補正のかかっていない LIO の位置。走り始めの一時的な状態],
    [白], [N/A], [情報が届いていない],
  ),
  caption: [自己位置の種類の表示],
) <tab-odom-color>

=== LIO の更新頻度の表示

`Lidar Odom Rate:` には、LIO が 1 秒間に何回位置を更新しているかが表示されます。

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*表示色*], [*値の目安*], [*意味と対応*],
    [緑], [9.5 Hz 以上], [正常],
    [黄], [5.0 〜 9.5 Hz], [処理が追いついていません。走行はできますが、
     他の重いアプリケーションを閉じてください],
    [赤], [5.0 Hz 未満], [位置がずれる恐れがあります。@err-lio-slow を参照してください],
    [白], [N/A], [LIO のデータが届いていません。@err-lio-slow を参照してください],
  ),
  caption: [LIO 更新頻度の表示],
) <tab-lio-color>

#tip[
  走行前にこの 3 つがすべて緑（`loc` モードでは GNSS が緑でなくても構いません）になっていることを
  確認してから走らせると、走行中のトラブルを大きく減らせます。
]

== 経路上の動作（属性） <subsec-nav-attr>

経路の各地点には属性を設定でき、ロボットはその地点で指定された動作をします。
属性の設定方法は @sec-waypoint を参照してください。

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*属性*], [*`value` の意味*], [*ロボットの動作*],
    [`normal`], [（使わない）], [そのまま通過する。速度は通常速度に戻る],
    [`stop`], [停止時間 [s]], [その地点で指定秒数だけ停止し、その後再開する],
    [`slow`], [制限速度 [m/s]], [次の地点まで指定速度まで減速して走る],
    [`wait`], [（使わない）],
    [その地点で停止し、#tsuyo[開始の指示を受けるまで待つ]。
     指示の出し方は @subsec-nav-pause を参照],
    [`pass_through`], [徐行速度 [m/s]（0 以下なら制限なし）],
    [次の地点まで、経路の左側の障害物を無視して徐行する。
     枝葉が張り出した通路などで使う（@subsec-obs-zone）],
  ),
  caption: [経路の属性と動作],
) <tab-wp-attr>

到着したかどうかは、地点ごとに設定した `xy_tolerance`（位置の許容誤差 [m]）と
`yaw_tolerance`（向きの許容誤差 [rad]）で判定されます。

#note[
  属性は、障害物を調べる範囲も決めます。
  たとえば `pass_through` の区間では、経路の左側の障害物では止まりません。
  属性ごとの範囲と、地点ごとに範囲を変える方法は @subsec-obs-zone を参照してください。
]

#note[
  `waypoint_manager` は、経路上で地点を#tsuyo[通り過ぎたことを検知すると自動的に次の地点へ切り替えます]。
  そのため、多少の行き過ぎでロボットが立ち往生することはありません。
  ただし `xy_tolerance` を極端に小さくすると、
  何度も同じ地点に近づき直そうとして進まなくなることがあります（@err-wp-stuck 参照）。
]

== 走行中の一時停止と再開 <subsec-nav-pause>

走行中のロボットを止めて待たせる方法は 3 つあります。
#tsuyo[走行をやめずに、あとから続きを走らせたい]ときに使います。

#figure(
  stable(
    columns: (auto, 1fr, auto),
    [*方法*], [*動作*], [*再開のしかた*],
    [`wait` 属性の地点], [その地点に着いたら停止して待つ], [開始の指示],
    [一時停止], [走行中の好きな場所で止める。止まる前に目指していた地点を覚えておく], [再開の指示],
    [スキップ], [いま目指している地点を飛ばして、次の地点へ向かう], [—],
  ),
  caption: [走行を止めずに待たせる方法],
) <tab-nav-pause>

=== RViz2 のパネルから操作する

自律走行中の RViz2 画面の右側には `Waypoint Start` パネルが表示されます。

#capture-todo("F-06", [自律走行中の RViz2 画面の `Waypoint Start` パネル。
  「WP \#N で待機中」と #btn[開始 (wait 解除)] ボタン、#btn[一時停止] #btn[再開] ボタンが写っているもの],
  height: 40mm)

#figure(
  stable(
    columns: (auto, 1fr),
    [*ボタン*], [*働き*],
    [#btn[開始 (wait 解除)]],
    [`wait` 属性の地点で待機中のロボットを、次の地点へ進ませます。
     待機中だけ押せます。パネルには「WP \#N で待機中」と表示されます],
    [#btn[一時停止]],
    [走行中のロボットをその場で止めます。
     パネルには「一時停止中 (再開すると WP \#N へ向かいます)」と表示されます],
    [#btn[再開]],
    [一時停止する前に目指していた地点へ、走行を再開します],
  ),
  caption: [`Waypoint Start` パネルのボタン],
) <tab-nav-panel>

#note[
  - `wait` の地点で待機している間は、一時停止はできません（パネルにその旨が表示されます）。
  - 押してから 2 秒たっても状態が変わらない場合は、指示が届いていません。もう一度押してください。
  - パネルに「waypoint_manager の状態を受信していません」と表示される場合は、
    経路の追従がまだ始まっていません。
]

=== 端末から操作する

RViz2 が使えないときは、端末から同じ指示を送れます。

#terminal[```bash
# wait の地点で待機中のロボットを進ませる
ros2 topic pub --once /start_waypoint std_msgs/msg/Empty "{}"
# 一時停止 / 再開
ros2 topic pub --once /pause_waypoint std_msgs/msg/Empty "{}"
ros2 topic pub --once /resume_waypoint std_msgs/msg/Empty "{}"
# いま目指している地点を飛ばす
ros2 topic pub --once /skip_waypoint std_msgs/msg/Empty "{}"
```]

#warn[
  一時停止は Nav2 の目標をいったん取り消して待つため、#tsuyo[何分止めても走行は中断されません]。
  一方、一時停止スイッチやモータの停止で止めた場合は、Nav2 の目標が残ったままになるため、
  長く止めると Nav2 が目標を諦めて、やり直しの処理が始まります。
  意図して長く止めるときは、一時停止を使ってください。
]

#danger[
  一時停止・`wait` は#tsuyo[ソフトウェアの指示による停止]です。
  人がロボットに近づいて作業するときは、必ず物理的な非常停止スイッチも押してください。
]

== 初期化動作と走行中の復旧 <subsec-nav-recovery>

=== 初期化動作（`gnss` モード）

`gnss` モードでは、走り始めの位置は GNSS と LIO の切り替えが安定するまで定まりません。
そこで `waypoint_manager` は、自己位置の種類が `LIO (raw)` 以外になるまで、
#tsuyo[点群を見て障害物を避けながら、ゆっくり前進します]（最高 0.3 m/s）。

- 地図や経路は使わず、点群だけで進む向きを決めます。
  障害物を避けたあとは、走り始めたときの進路の線に戻ります。
- 進める向きがない場合は、その場で旋回できるときだけ旋回し、それもできなければ止まって待ちます。
- 50 秒たっても切り替えが安定しない場合は、エラーで終了します（@err-switch-timeout）。

切り替えが安定すると、初期化中に記録した障害物を消してから自律走行に移ります。
このとき、ロボットが Nav2 の障害物地図の上で#tsuyo[動けない位置]（壁に近すぎるなど）にいれば、
旋回と前進で抜け出してから走り出します。

#note[
  初期化動作の様子は、RViz2 の「Initial Motion (gnss switch)」で見られます。
  検出した障害物が柱（赤・橙・黄）で、進もうとしている向きが水色の矢印で表示されます。
]

=== 走行中の復旧

走行中に次のことが起きると、`waypoint_manager` は止まって復旧し、
同じ地点への目標を送り直します。

#figure(
  stable(
    columns: (auto, 1fr, auto),
    [*できごと*], [*判定のしかた*], [*既定で復旧するモード*],
    [スタックした],
    [Nav2 が目標を諦めた、または 30 秒のあいだ目指す地点に 0.3 m 以上近づかない。
     障害物で止まっている間（`WAIT_BLOCKED`）、`stop` / `wait` の地点、一時停止中は数えない],
    [`gnss`],
    [自己位置を見失った],
    [`gnss`：自己位置の種類が `GNSS (switch)` / `LIO (switch)` 以外のまま 2 秒たった。\
     `loc`：地図との照合が 3 回続けて失敗した],
    [なし（設定で有効にできる）],
  ),
  caption: [走行中の復旧],
) <tab-nav-recovery>

- #tsuyo[スタックした]ときは、障害物の記録を消し、動けない位置なら抜け出してから走り出します。
  同じ地点で 3 回抜け出しても進めないときは、目標の送り直しだけを続けます。
- #tsuyo[自己位置を見失った]ときは、戻るまで待ちます。
  `gnss` モードでは、待つ間も障害物を避けながら進みます（60 秒まで）。
  見失っている間、RViz2 には `[RELOCALIZE]` と表示されます。

#console(title: "スタックから復旧したときの端末（例）")[```
[WARN] [nav2_waypoint_manager_executor]: ウェイポイント 5 へのゴールが ABORTED になりました (Nav2 のリカバリで抜け出せず)
[WARN] [nav2_waypoint_manager_executor]: 復旧を始めます (理由: aborted, ウェイポイント 5)
[INFO] [nav2_waypoint_manager_executor]: 抜け出しました
[INFO] [nav2_waypoint_manager_executor]: 復旧しました. ウェイポイント 5 へのゴールを送り直します
```]

#note[
  `loc` モードでは、既定ではどちらの復旧も行いません
  （Nav2 が目標を諦めたときに、同じ地点への目標を送り直すだけです）。
  有効にするには、`waypoint_manager` のパラメータ `recovery_in_localization_mode` を `true` にします。
  `gnss` モードで自己位置を見失ったときの復旧は `lost_recovery_in_gnss_mode` で有効にします。
  パラメータの一覧は @tab-pkg-wp-params を参照してください。
]

よく調整するパラメータを @tab-nav-recovery-params に示します。

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*パラメータ*], [*既定値*], [*意味*],
    [`initialize_mode`], [`avoid`], [初期化動作。`avoid`：障害物を避けて進む / `straight`：直進のみ（従来の動作）],
    [`initialize_cmd_vel_linear_x`], [0.3], [初期化動作の最高速度 [m/s]],
    [`initialize_side_margin`], [0.4], [初期化動作で障害物から左右に空ける幅 [m]],
    [`initialize_stop_distance`], [0.6], [前方の空きがこれ未満の向きには進まない [m]],
    [`initialize_escape_costmap`], [`True`], [初期化後、動けない位置なら抜け出す],
    [`recovery_enable`], [`True`], [走行中の復旧を行う],
    [`lost_recovery_in_gnss_mode`], [`False`], [`gnss` モードで自己位置を見失ったときも復旧する],
    [`recovery_in_localization_mode`], [`False`], [`loc` モードでも復旧する],
    [`stuck_time` / `stuck_distance`], [30.0 / 0.3], [スタックとみなす時間 [s] と距離 [m]],
    [`stuck_max_retries`], [3], [同じ地点で抜け出しを試す回数],
    [`relocalize_timeout`], [60.0], [見失っている間に障害物を避けて進む時間の上限 [s]],
  ),
  caption: [初期化動作と復旧の主なパラメータ],
) <tab-nav-recovery-params>

#note[
  パラメータは、#path[scripts/navigation/nav_single_map.sh]（マルチマップでは `nav_multi_map.sh`）の
  `ros2 run waypoint_manager waypoint_manager ... --ros-args` の行に
  `-p <名前>:=<値>` を追加して変更します。
]

== 停止のしかた <subsec-nav-stop>

=== 通常の停止

+ メイン画面の #btn[ロボット停止] をクリックします。
+ 「自律走行プログラムを終了します... 2秒後に自動的にメインページに戻ります。」と表示されます。
+ 走行に関係するプロセスがすべて終了し、開いていた端末が閉じます。
+ メイン画面の「現在のモード」が「停止モード」に戻ります。

#figure(
  image("img/g_msg_stop.png", width: 72%),
  caption: [#btn[ロボット停止] を押した直後の画面],
) <im-nav-stopmsg>

#note[
  #btn[ロボット停止] は、走行スクリプト本体・Nav2・自己位置推定・モータドライバ・
  `waypoint_manager` をまとめて終了させます。
  マルチマップ走行の繰り返しループもここで止まります。
]

=== GUI が使えないときの停止

ブラウザが閉じてしまった、GUI が反応しないなどの理由で #btn[ロボット停止] が押せない場合は、
「データ取得」や「自律走行」の開始時に一緒に開く
#tsuyo[「ロボットプログラム停止用ポップアップ」]（@sub15）を使ってください。
「ロボットプログラムを停止しますか？」の問いに #btn[OK] を押すと、すべてのノードが停止します。

それも使えない場合は、端末から直接次のコマンドを実行します。

#terminal[```bash
cd ~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2
./scripts/ctrl/web_kill_all_rosnode.sh
```]

#danger[
  上記はいずれも #tsuyo[ソフトウェア的な停止]です。反映まで数秒かかることがあります。\
  ロボットが人や物に接触しそうな状況では、ソフトウェアの操作を試す前に、
  #tsuyo[必ず物理的な非常停止スイッチを押してください]。
]

#pagebreak()
