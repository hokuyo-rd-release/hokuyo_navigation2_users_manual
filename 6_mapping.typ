#import "utils.typ": *

= マッピング <sec-mapping>

「マッピング」は@sec-get-data で取得した rosbagをデシリアライズすることで3D点群地図(pcd)を作成することを指します。
本章ではマッピングのモードと操作手順について説明します。pcd を 2D占有格子地図(pgm) に変換する手順もマッピングの画面から操作しますが、これは手順の都合上、@sec-2d-map で説明します。

== マッピングモードの説明
マッピングボタンをクリックすると下記 `p2o, lio_raw, pcd2pgm` の3種類のモードが使用できます。
p2oに関しては、さらに3つのサブモードがあり、GNSSの受信状況に応じて使い分けます。\
/ `p2o`: グラフベース最適化を用いて3D点群地図を作成します。p2o には、下記3つのモードがあり、それぞれを使用するために、GNSSの受信状況に応じて使い分けます。
  rosbag をシリアライズして生データを解析するため高速に実行可能です。他のパラメータも地図作成コンフィグから設定可能です。詳細は、@sec-config と、@tab-bag-topics を参照して下さい。
  
  #text(size: 9pt)[
  - GNSS補正モード： #tsuyo[GNSSを使ってLIOを補正することで地図作成するモードです。] RTK-GNSSのROSトピック `sensor_msgs/NavSatFix` の内、地図作成コンフィグで設定したGNSSの共分散の閾値以下の高精度な緯度・経度・高度データだけを抽出し、それを拘束条件としてLIOの軌跡を最適化します。GNSSのデータだけで地図を作るわけではありません。
    デフォルトの地図作成モードです。使用するトピックは、@tab-bag-topics の地図作成コンフィグで指定された、 `nav_msgs/Odometry`, `sensor_msgs/PointCloud2, sensor_msgs/NavSatFix` の3種類です。地図作成コンフィグで `slam_mode` パラメータを `gnss` に設定した際に使用されます。
    GNSS の共分散の閾値以下の fix トピックの割合が `fix_rate` %を下回ると、#tsuyo[地図作成を中止します]（@err-fix-rate）。
  - IMU補正モード： IMUデータを用いてLIOを補正することで地図作成するモードです。 @sec-config で解説した地図作成コンフィグで `slam_mode` パラメータを `gravity` と設定することで使用可能です。
    使用するトピックは、@tab-bag-topics の `nav_msgs/Odometry, sensor_msgs/PointCloud2, sensor_msgs/Imu` の3種類です。
  - z軸0補正モード： #tsuyo[GNSS を使わずに]、LIO の軌跡を平面（z=0）に引き寄せる制約をかけて、3D点群地図の鉛直方向の反りを軽減するモードです。
    地図作成コンフィグで `slam_mode` パラメータを `pseudo_z0` と設定することで使用できます。
    使用するトピックは `nav_msgs/Odometry` と `sensor_msgs/PointCloud2` の 2 種類です。
    GNSS の原点は仮の値（`35.0,135.0,40.0`）になるため、GNSS モードの自律走行には使えません。
  ]

/ `lio_raw`: LIOを補正せず、3D点群をLIOの軌跡に沿って並べて地図を作るモードです。LIOは移動距離に応じて累積誤差が蓄積するため、目安として、100m以上直進する場合、進行方向に対して鉛直方向の反りが発生する可能性があります。例えば、GNSSが使用できない屋内環境等で、IMU補正モードと併用して活用してください。
  @sec-config の地図作成コンフィグで使用されるパラメータの内 `pointcloud_topic, lio_topic, pc_save_distance` はp2oと共用で, `orig_frame, target_frame` は本モード固有のパラメータです。\
/ `pcd2pgm`: p2o, lio_raw で生成した3D点群地図をpgm形式の2D占有格子地図に変換します。@sec-config の地図作成コンフィグで使用されるパラメータの内 `thre_z_min, thre_z_max, map_resolution, thres_point_count, flag_pass_through, thre_radius` を使用します。
  変換の際に使用するwaypointファイルを選択すると、waypointに沿って2D地図の経路上の静的障害物を除去することができます。詳細は @sec-2d-map で解説します。

== 3D地図の作成
以下、「p2o」モードを例として説明しますが、「lio_raw」モードでも操作は同じです。

+ @sub3 「マッピング」ボタンをクリックします。
+ @sub25 で「p2o」ボタンをクリックします。

#figure(
  grid(
    columns: (1fr, 1.2fr),
    gutter: 10pt,
    [#figure(image("img/g_popup_mapping.png", width: 100%), caption: [マッピングモードの選択画面]) <sub25>],
    [#figure(image("img/g_browse_rosbag.png", width: 100%), caption: [ROS Bag ブラウザ（rosbag の選択）]) <sub26>],
  ),
  caption: [マッピングモードの選択画面],
) <im13>

+ @sub26 の「ROS Bag ブラウザ」で、地図作成に使用する rosbag のフォルダの行をクリックします。
  下に「選択中: <名前>」と表示されたら、#btn[ディレクトリを選択 (<名前>)] をクリックします。
+ @sub27 の「ROS Bag 処理設定」画面が開きます。次の順に確かめます（各項目は @subsec-mapping-check）。
  + 「ROS Bag の内容」で、使うトピックが記録されているかを確かめます。
  + 「出力ファイル/マップ名:」に、作る地図の名前を入れます。初期値は rosbag のフォルダ名です。#footnote[以前に作成した地図と同じ名前を入力した場合上書きされるため注意が必要です。p2o では `data/<地図名>/` の中身も消してから作り直します。]
  + 「パラメータ設定ファイル (CSV):」で、使う地図作成コンフィグを選びます。
    選ばない場合は `config/hokuyo_slam_topics_cfg.csv` が使われます。
  + 「設定チェック」に ⛔ が出ていないことを確かめます。
+ #btn[P2O マッピングを開始]（lio_raw では #btn[LIO-RAW マッピングを開始]）をクリックすると処理が開始されます。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 10pt,
    [#figure(image("img/g_rosbag_check.png", width: 100%), caption: [ROS Bag 処理設定画面（設定ファイルの選択と設定チェック）]) <sub27>],
    [#figure(image("img/28.png", width: 100%), caption: [実行中の「実行ログ」欄]) <sub28>],
  ),
  caption: [地図作成の様子],
) <im14>

+ 処理中は、画面の「実行ログ」欄に処理の様子が表示され、「処理を続行中です... (経過時間: N秒)」と出ます。
  処理の出力は @sub28 の「実行ログ」欄に流れます。GUI サーバを画面のある PC の端末から起動している場合は、同じ内容の端末も開きます。#footnote[実行時間はrosbagのサイズに依存しますが、およそ30秒 ～ 1分程度です。]
+ 「P2O マッピングが完了しました。マップ名: <地図名>。」と表示されたら完了です。次のボタンが使えます。
  - #btn[3Dビューアで確認]：Map Viewer が起動します。
    3D地図・経路が自動で作成されているので、@sub30 の画面で「PCDファイル」と「ウェイポイントファイル」からファイルを選択し、「選択した要素をロード」ボタンをクリックすると
    Map Viewer でデータを確認することができます。
  - #btn[PCDマップをダウンロード]：作った 3D 地図をダウンロードします。
  - #btn[再設定]：設定を変えて、もう一度実行します。

  失敗した場合は「処理が失敗しました。」「❌ エラーが発生しました。ログを確認してください。」と表示されます。
  「実行ログ」欄の説明を読んで対処してください（@subsubsec-mapping-log）。

#figure(
  grid(
    columns: (1fr, 1.1fr),
    gutter: 10pt,
    [#figure(image("img/29.png", width: 100%), caption: [地図作成実行後の画面]) <sub29>],
    [#figure(image("img/30.png", width: 100%), caption: [3D Viewerで経路と地図を確認]) <sub30>],
  ),
  caption: [3D地図と経路の確認],
) <im15>

#figure(
  image("img/31.png", width: 95%),
  caption: [3D Viewer上で3D点群地図と経路を表示],
) <im16>

+ 実行完了後、@sub29 のブラウザタブと、開いた場合は端末を閉じて下さい。

=== ROS Bag 処理設定画面の見方 <subsec-mapping-check>
==== ROS Bag の内容
選んだ rosbag の中身が表示されます（@im-mapping-baginfo）。ターミナルで `ros2 bag info` を実行しなくても、ここで確かめられます。

#figure(
  image("img/g_rosbag_top.png", width: 62%),
  caption: [ROS Bag 処理設定画面の上部（ROS Bag の内容）],
) <im-mapping-baginfo>

#figure(
  stable(
    columns: (auto, 1fr),
    [*表示*], [*内容*],
    [概要], [記録時間、記録開始、トピック数、メッセージ数、ファイルサイズ、保存形式],
    [記録されているトピック（N件）], [トピック名、種類（日本語の説明付き）、件数、周波数（「約 X Hz」）、座標系（frame_id → child_frame_id）。
      件数が 0 のトピックには「（データなし）」と付きます],
    [このROS Bagで使われている座標系（N件）], [座標系の名前と、TF の親子関係],
  ),
  caption: [ROS Bag の内容の表示],
) <tab-mapping-baginfo>

==== 設定チェック
選んだ地図作成コンフィグと rosbag の中身を照らし合わせ、食い違いを表示します。
設定ファイルを選び直すたびに、もう一度チェックします。

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*記号*], [*重さ*], [*意味*],
    [⛔], [エラー], [このまま実行すると失敗するか、中身のない地図ができる可能性が高い],
    [⚠️], [注意], [確かめたほうがよい点がある],
    [ℹ️], [情報], [参考情報],
    [✅], [問題なし], [確認できた項目。「確認できた項目 (N件)」にまとめて表示します],
  ),
  caption: [設定チェックの表示],
) <tab-mapping-check>

主に次の点を調べます。

- 設定ファイルの形式：1 行目の見出し、行の並び順、空欄、数値であるべき項目、`thre_z_min` < `thre_z_max`、
  `slam_mode` が `gnss` / `gravity` / `pseudo_z0` のどれか
- トピック：モードに必要なトピックが設定されているか、rosbag に記録されているか、件数が 0 でないか、種類が合っているか。
  rosbag にない場合は、同じ種類の候補を示します
- 座標系（lio_raw のみ）：`orig_frame`・`target_frame` が、オドメトリや点群の座標系と合っているか

まとめに「設定とROS Bagの内容に、目立った食い違いはありません。」と出ていれば問題ありません。
⛔ がある状態で開始しようとすると、本当に実行してよいか確認されます。

#note[
  設定ファイルを選ばないと「パラメータ設定ファイルが選ばれていないため、ROS Bagとの照合はできていません。」と表示されます。
  この場合も `config/hokuyo_slam_topics_cfg.csv` で実行できますが、事前の照合はされません。
]

==== この画面で設定を直す
#tsuyo[設定ファイルを選んだら、別の画面に移らずにその場でチェックと修正ができます。]
折りたたみの「パラメータ設定ファイルを編集する」を開くと、選んだ設定ファイルが「項目 / 指定値 / デフォルト値」の表で表示されます（@im-mapping-editor）。

- トピック名と座標系の欄は、#tsuyo[選んだ rosbag に実際に記録されているもの]から選べます。
  「★」が付いた緑の候補がおすすめの値で、赤で「（このROS Bagにはありません）」と出ている値は rosbag に記録されていません。
- #btn[保存して再チェック] を押すと、ファイルに保存して、すぐに設定チェックをやり直します。
  「保存するファイル名:」を別の名前にすると、新しいファイルとして保存され、そのファイルが選ばれた状態になります。
- #btn[編集を取り消す] で、保存されている内容に戻ります。

操作の詳細は @subsec-config-editor と同じです。

#figure(
  image("img/g_rosbag_editor.png", width: 62%),
  caption: [ROS Bag 処理設定画面で設定ファイルを編集しているところ],
) <im-mapping-editor>

==== 実行ログ <subsubsec-mapping-log>
実行を始めると、「実行ログ」欄に処理の出力が表示されます。
エラーや注意が出ると、その#tsuyo[原因と対処を日本語で説明する欄]が追加されます。
処理の終わりには「正常に終了しました」「終了しましたが、エラーが記録されています」「途中で終了しました」のどれかが表示されます。

- #btn[ログをコピー] を押すと、ログ全体をコピーできます（`http://` で開いている場合は「ログを選択しました (Ctrl+C)」と出るので、Ctrl+C でコピーしてください）。
- #tsuyo[うまくいかないときは、このログをそのまま担当者に送ってください。]
- ログは `hokuyo_navigation2/log/gui/<モード>_<名前>_<日時>.log` にも保存されます（新しいものから 50 本まで）。

=== 正常に終わったかの見分け方 <subsubsec-mapping-success>

地図ができなかった場合は、画面に「処理が失敗しました。」と表示されます。
ただし、地図ができても#tsuyo[点が少なすぎて使えない]ことがあります。
次の 3 点で必ず確認してください。

#fstep(1, [実行ログの最後を読む], [
  #tsuyo[完了フラグの作成メッセージが出ていれば、処理は最後まで進んでいます。]

  #console(title: "p2o が正常に完了したときの端末（実行例）")[```
run_p2o
step 1: res=0.239873, convergence_score=0.614554 time=0.001492s
step 2: res=2.28576, convergence_score=0.706754 time=0.004373s
（中略：数百行の step が流れます）
step 300: res=0.172192, convergence_score=0.881252 time=0.00087s
data/demo_site/output.p2o: 0.407209s
Processing topic (mcap): /hokuyo3d/hokuyo_cloud2
Saved 112 point cloud files (mcap).
  PointCloud Distance Filter: 1 m
  Waypoint Distance Filter: 4 m
結合した点群: 14 枚 / 112 枚中 (合計 38196 点)
PCDファイルを保存しました: demo_site_Acord.pcd
Waypointファイルを保存しました: .../waypoints/demo_site.json
点群の平行移動を開始します。
点群の平行移動を終了しました。
P2O SLAM completion flag created: .../map/demo_site.P2O_DONE
```]

  #console(title: "lio_raw が正常に完了したときの端末（実行例）")[```
LIO-RAW処理とPCDファイル抽出を開始します... (入力Bag: 2026-08-07-14-27-demo-site, 出力PCD: demo_site.pcd)
Config: PCD=/hokuyo3d/hokuyo_cloud2, ODOM=/rsf/lio_imu_rate_odom, TF=/dummy_tf
Config: Frames=yvt -> lio_odom
Found MCAP file: .../rosbag/2026-08-07-14-27-demo-site/..._0.mcap
Starting data processing...
  [Index 00000] Waypoint added at (-0.06, -0.01). Total: 1
  [Index 00255] Waypoint added at (3.97, -0.14). Total: 2
  [Index 00362] Waypoint added at (8.13, -0.12). Total: 3

--- Processing Finished ---
Total points saved: 30021 points.
✅ Saved map successfully to .../map/demo_site.pcd (Binary/Compressed format)
✅ Waypoints saved successfully to .../waypoints/demo_site.json
   Total waypoints: 3
Building package hokuyo_navigation2 to include new map files...
Summary: 1 package finished [0.59s]
LIO-RAW処理とPCDファイル抽出が完了しました。
```]

  #tsuyo[点の数と経路点の数を必ず見てください。]
  p2o では `結合した点群: N 枚 / M 枚中 (合計 ... 点)`、
  lio_raw では `Total points saved:` と `Total waypoints:` が該当します。
  #tsuyo[`0 枚` や `0 点` になっていれば、地図として使えません。]

  点の数は `pc_save_distance` の設定で変わります。
  少なすぎると感じたら値を小さくしてください（@tab-pcsave-density）。
])

#fstep(2, [ファイルの大きさを確認する], [
  #terminal[```bash
ls -lh ~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2/map/<地図名>.pcd
```]

  #tsuyo[数百 KB 未満のときは、ほぼ空の地図です。]
  数十メートル走った rosbag なら、通常は 1 MB 以上になります。
])

#fstep(3, [3D Viewer で目視する], [
  地図を読み込んで、走った経路の形になっているかを確認します。
  点がまばらだったり、同じ場所が二重にずれて写っていたりする場合は
  作り直しが必要です（@subsec-mapping-choose）。
])

#note[
  設定の誤りごとに何が起きるかは @tab-mapping-misconfig に、
  「コアダンプ」と表示されて強制終了する条件は @tab-mapping-coredump に
  一覧をまとめています。
]

#warn[
  #tsuyo[`Config:` から始まる行は必ず読んでください。]
  ここに表示されるトピック名とフレーム名が実際のデータと合っていないと、
  地図ができません。
  確認方法は @subsubsec-config-checktopic と @subsubsec-config-checkframe を参照してください。
]

#tip[
  rosbag にどのトピックが入っているかは、ROS Bag 処理設定画面の「ROS Bag の内容」で確認できます（@tab-mapping-baginfo）。
  ターミナルでは、次のコマンドでも確認できます。
  コンフィグの `pointcloud_topic` と `lio_topic` が
  #tsuyo[`Count:` が 0 でない行]に含まれている必要があります。

  #terminal[```bash
ros2 bag info ~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2/rosbag/<rosbag名>
```]

  #console(title: "確認の表示例")[```
Topic information: Topic: /fix | Type: sensor_msgs/msg/NavSatFix | Count: 28 | ...
                   Topic: /hokuyo3d/hokuyo_cloud2 | Type: sensor_msgs/msg/PointCloud2 | Count: 537 | ...
                   Topic: /rsf/lio_lidar_rate_odom | Type: nav_msgs/msg/Odometry | Count: 536 | ...
```]
]

=== p2o 地図の説明
p2o により作成された3D地図は、UTM座標系を基準座標が原点 `origin` となるように並行移動したものです。
基準座標とは、その計測エリアの基準となる中心点のことで、この中心点からの相対的なメートル差分として扱われます。
並行移動後の地図は、`origin` を原点しており、3D Viewer 上の `x` を東、`y` を北、`z` を鉛直上方としております。
p2o 実行後は、3D地図のみではなく、計測エリアの基準となる中心点と、緯度・経度・高度の初期位置、初期姿勢(UTM座標系の `x` 方向を(0, 0, 0, 1)としたクォータニオン)と初期位置が
#path[~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2/data/\<地図名\>/] に出力されます。

=== lio_raw 地図の説明
lio_rawにより作成された3D地図は、オドメトリ座標系を基にした3D地図です。センサの起動した位置を原点、その際の `x` 方向を初期姿勢(0, 0, 0, 1)とします。
センサ正面方向を `x`, センサから見て正面左方向を `y`、センサ正面から見て鉛直上方を `z` となります。
lio_raw実行後は、3D地図のみではなく、これらの初期位置、初期姿勢が #path[~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2/data/\<地図名\>/] にテキストとして出力されます。

== モードの選び方 <subsec-mapping-choose>

どのモードで作ればよいか迷ったときは、@tab-mapping-choose を参考にしてください。

#figure(
  stable(
    columns: (1fr, auto, 1fr),
    [*環境*], [*モード*], [*設定*],

    [空の開けた屋外。RTK-GNSS が安定して受信できる],
    [`p2o`],
    [`slam_mode` を `gnss` にする（既定）],

    [屋内、屋根の下、地下。GNSS がまったく使えない],
    [`p2o`],
    [`slam_mode` を `gravity` にして IMU 補正モードで作る。
     反りが残る場合は `pseudo_z0` にする],

    [GNSS が途切れがちで、fix 率が足りずに中止される],
    [`p2o`],
    [`gnss_cov_thre` を大きくするか、`slam_mode` を `pseudo_z0` にする],

    [GNSS も使えず、`p2o` でも失敗する。距離が短い],
    [`lio_raw`],
    [設定変更は不要。ただし長距離ではゆがみます],
  ),
  caption: [環境に応じたマッピングモードの選択],
) <tab-mapping-choose>

#tip[
  マッピングはロボットを動かさずに実行でき、#tsuyo[何度でもやり直せます]。
  同じ rosbag に対してモードやパラメータを変えて作り直し、
  3D Viewer で見比べて一番良いものを採用するのが確実です。\
  ただし、#tsuyo[同じ地図名を指定すると上書きされます]。
  比較したいときは別の名前を付けてください。
]

#warn[
  マッピング開始時、端末の先頭に#tsuyo[読み込まれた設定値の一覧]が表示されます。
  設定を変更したときは、ここが意図どおりになっているか必ず確認してください。
  `WARNING: Config file not found at ...` と出ている場合は、
  設定ファイルが読めておらず既定値で動いています（@err-csv-order）。
]

== GNSS の品質を確認する <subsec-mapping-gnsslog>

`p2o` を GNSS 補正モードで実行すると、
その rosbag に含まれる GNSS データの品質が CSV として出力されます。
「地図がゆがむ」「GNSS 補正が効いていない気がする」というときは、ここを確認してください。

/ 出力先: #path[~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2/gnss_log/]
/ ファイル名: `<地図名>_gnss_cov_<gnss_cov_threの値>.csv`

このファイルには、#tsuyo[設定した精度のしきい値（`gnss_cov_thre`）を満たしたデータの割合（fix 率）]
が記録されています。

#note[
  マッピング実行時、この fix 率が地図作成コンフィグの `fix_rate` を下回ると、
  次のように表示され、#tsuyo[地図作成を中止します]。地図は作られません。

  #console(title: "fix 率が低いときの表示")[```
fix トピックの共分散のfix率が 12.5% です。gnss_cov_threの値を大きくしてください。
Error: fix率が fix_rate (30%) を下回ったため、処理を中止します。
       gnss_cov_thre の値を大きくするか、slam_mode を pseudo_z0 にしてください。
```]

  対処方法は @err-fix-rate を参照してください。
]

=== CSV の中身の読み方 <subsubsec-gnsslog-read>

出力される CSV は、#tsuyo[先頭 4 行に要約]が、5 行目以降に個々の測定値が並ぶ形式です。
表計算ソフトで開くほか、端末でも確認できます。

#terminal[```bash
cd ~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2/gnss_log
head -4 <地図名>_gnss_cov_0.01.csv
```]

#console(title: "GNSS 品質ログの先頭 4 行（実行例）")[```
北方向のfix率[%],東方向のfix率[%],鉛直方向のfix率[%]
92.8571428571,92.8571428571,0.0000000000
北方向のばらつきの平均[m],東方向のばらつきの平均[m],鉛直方向のばらつきの平均[m]
0.0061515357,0.0061515357,0.0984245714
```]

#figure(
  stable(
    columns: (auto, 1fr),
    [*行*], [*意味*],
    [1〜2 行目],
    [#tsuyo[fix 率]。`gnss_cov_thre` 以下の精度だった測定の割合［%］。
     このうち#tsuyo[いちばん左（北方向）の値]がコンフィグの `fix_rate` と比較されます],
    [3〜4 行目],
    [ばらつきの平均［m］。値が小さいほど精度が高いことを表します],
    [5 行目以降],
    [1 回ごとの測定のばらつき。細かく調べたいときに使います],
  ),
  caption: [GNSS 品質ログの構成],
) <tab-gnsslog-format>

#note[
  上の例では北方向の fix 率が `92.86%` で、
  コンフィグの `fix_rate`（既定 `30`）を上回っているため、
  #tsuyo[GNSS を使った補正で地図が作られます]。
  鉛直方向の fix 率が `0.00%` になっていますが、
  判定に使われるのは北方向の値のみのため問題ありません。
]

== うまくいかないときは <subsec-mapping-trouble>

#tip[
  端末に表示された文言から原因を引くための
  #tsuyo[逆引き表]を @subsec-msg-index に用意しています。
  エラーの文言が本節の一覧に無い場合は、そちらを参照してください。
]

#figure(
  stable(
    columns: (1fr, auto),
    [*症状*], [*参照先*],
    [`エラー: ... に数値として読めない値が指定されました` と出る], [@err-savedist-nan],
    [`Segmentation fault (core dumped)` と出て終了する], [@err-runp2o-segv],
    [`Topic '...' not found in bag file.` と出る], [@err-topic-pc],
    [`can't open file: data/<地図名>/center_utm.txt` と出る], [@err-topic-lio],
    [`Error (ROS 2): Topic '...' not found` と出て処理が始まらない], [@err-topic-gnss],
    [`No point clouds were saved ...` だけ出て地図ができない], [@err-frame-mismatch],
    [「'run_p2o' 実行ファイルが見つかりませんでした」と出る], [@err-no-runp2o],
    [「Path ... does not exist」と出て終了する], [@err-bag-notfound],
    [端末がすぐ閉じる／何も表示されない], [@err-mapping-nostart],
    [`ModuleNotFoundError` などが出る], [@err-py-module],
    [p2o を実行しても何も起こらずに終わる], [@err-p2o-nogo],
    [GNSS のエラーが出て `p2o 開始` に進まない], [@err-gnsslog-fail],
    [「can't open file: ... center_utm.txt」と出る], [@err-no-valid-gnss],
    [「output.p2o is empty」と出て止まる], [@err-p2o-empty],
    [「run_p2o optimization failed」と出て止まる], [@err-p2o-optfail],
    [「Skipping malformed log line」が大量に出る], [@err-concat-broken],
    [「fix率が fix_rate (N%) を下回ったため、処理を中止します」と出る], [@err-fix-rate],
    [地図の座標が現場とかけ離れている], [@err-utm-zone],
    [IMU 補正モードで「Topic not found or not PointCloud2」と出る], [@err-gravity-mcap],
    [IMU 補正モードで「IMU topic ... not found」と出る], [@err-gravity-topic],
    [`lio_raw` が「pcd_tf_extractor.py がエラーコード ...」で止まる], [@err-lioraw-fail],
    [`lio_raw` は成功したのに地図が空], [@err-lioraw-silent],
    [完了と表示されたのに地図ができていない], [@err-flag-only],
    [ブラウザが「処理中」のまま終わらない], [@err-mapping-stuck],
    [設定チェックに ⛔ が出る], [@subsec-mapping-check],
    [設定を変えたのに反映されない], [@err-csv-order],
    [処理の途中で端末が突然閉じる], [@err-oom],
    [以前に作った地図が消えた], [@err-map-overwrite],
  ),
  caption: [マッピングでよくある症状],
) <tab-mapping-trouble>

#pagebreak()