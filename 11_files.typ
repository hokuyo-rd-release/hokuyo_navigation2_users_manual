#import "utils.typ": *

= ファイル管理とデータ変換ツール <sec-files>

本章では、作成した地図・経路・設定ファイルを整理する方法と、
rosbag を扱う補助ツールの使い方を説明します。
地図作成コンフィグの編集画面は @subsec-config-editor で、地図や経路の中身の編集は @sec-waypoint と @sec-2d-map で説明します。

#plain[
  この章は#tsuyo[現場作業の合間の「片づけ」]の章です。
  地図や経路が増えてくると、どれが最新か分からなくなります。
  名前の付け方と控えの取り方を決めておくと、現場で迷わずに済みます。
]

== ファイル管理画面を開く <subsec-files-open>

メイン画面の #btn[ファイル管理] を押すと、@im-files-popup の選択画面が出ます。
管理したいファイルの種類を選んでください。それぞれ別のタブで開きます。

#figure(
  image("img/g_popup_filemgmt.png", width: 62%),
  caption: [ファイル管理の種類を選ぶ画面],
) <im-files-popup>

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*ボタン*], [*対象フォルダ*], [*入っているもの*],
    [#btn[マップ管理]], [#path[map/]],
    [3D 点群地図（`.pcd`）、2D 地図（`.pgm`、`.yaml`）],
    [#btn[ウェイポイント管理]], [#path[waypoints/]],
    [経路ファイル（`.json`）],
    [#btn[設定ファイル管理]], [#path[config/]],
    [地図作成コンフィグとシナリオファイル（`.csv`）],
  ),
  caption: [ファイル管理の 3 つの入口],
) <tab-files-kinds>

#warn[
  #btn[ファイル管理] は#tsuyo[停止モードのときだけ]押せます。
  灰色で押せない場合は、先に #btn[ロボット停止] を押してください（@err-btn-disabled）。
]

== 地図ファイルの管理 <subsec-files-map>

#btn[マップ管理] を開くと、@im-files-map のように #path[map/] の中身が一覧されます。

#figure(
  image("img/g_files_map.png", width: 88%),
  caption: [マップファイル管理の画面],
) <im-files-map>

=== 1 つの地図を構成する 4 つのファイル

1 つの地図は、@tab-files-set の 4 つのファイルの組で成り立っています。
#tsuyo[拡張子を除いた名前は、必ずすべて同じ]にしてください。

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*ファイル*], [*場所*], [*役割*],
    [`<名前>.pcd`], [#path[map/]], [3D 点群地図。`loc` モードの自己位置推定に使う],
    [`<名前>.pgm`], [#path[map/]], [2D 地図の画像。Nav2 の経路計画に使う],
    [`<名前>.yaml`], [#path[map/]], [2D 地図の縮尺と原点の情報],
    [`<名前>.json`], [#path[waypoints/]], [経路（ウェイポイント）],
  ),
  caption: [1 つの地図を構成するファイル],
) <tab-files-set>

#danger[
  名前が 1 つでも食い違うと、自律走行の開始時に地図が読み込めず失敗します。
  症状と直し方は @err-map-name と @err-mapserver-timeout を参照してください。
]

#note[
  上記のほかに #path[data/\<名前\>/] というフォルダも自動で作られ、
  初期位置（`init_pose.txt`）と原点の緯度経度（`init_lat_lon_alt.txt`）が入っています。
  初期位置は Map Viewer で変えられます（@subsec-viewer-initpose）。
  Map Viewer で地図を作り直したり（@subsec-2dmap-params）、Google から作ったり（@subsec-viewer-google-map）した地図には、
  元の点群（`source_points.pcd`）と作ったときの設定（`map_params.json`）も入ります。
  #tsuyo[このフォルダは GUI のファイル管理からは見えません。]
  別のパソコンへ地図を移すときは、忘れずに一緒にコピーしてください（@err-init-pose）。
]

=== 名前を変える

一覧の#tsuyo[ファイル名の文字をダブルクリック]すると、その場で書き換えられます。
入力後に別の場所をクリックすると確定します。

#fstep(1, [`.pcd`、`.pgm`、`.yaml` のどれか 1 つの名前を変える], [
  マップ管理では、1 つの名前を変えると、#tsuyo[同じ名前の `.pcd`・`.pgm`・`.yaml` がまとめて変わります]。
])
#fstep(2, [`.yaml` の中の画像ファイル名を直す], [
  `.yaml` の中の `image:` には、変える前の `.pgm` の名前が書かれたままです。
  `.yaml` の行の #btn[テキスト編集] を押して、`image: <古い名前>.pgm` を `image: <新しい名前>.pgm` に直して保存してください。
  直さないと、自律走行の開始時に 2D 地図が読み込めません。
])
#fstep(3, [ウェイポイント管理のタブで `.json` も同じ名前に変更する], [
  経路ファイルは別のフォルダにあるため、別タブでの操作になります。
])
#fstep(4, [端末で #path[data/] のフォルダ名も変更する], [
  #terminal[```bash
cd ~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2/data
mv <古い名前> <新しい名前>
```]
])

#warn[
  拡張子（ピリオドより後ろ）は変更できません（@err-ext-change）。
  また、すでに同じ名前がある場合は拒否されます（@err-file-exists）。
]

#tip[
  名前には#tsuyo[半角英数字、`_`、`-` だけ]を使ってください。
  空白や日本語を含めると、マッピングや自律走行の実行時に
  引数が途中で切れて失敗します（@err-missing-arg）。

  現場名と日付を組み合わせると管理しやすくなります。\
  例: `toyonaka_1f_20260401`
]

=== 削除する

次のどちらかで削除します。どちらも、削除してよいか確認されます。
- 行の右の #btn[削除] を押す
- 行の左端のチェックボックスを入れて（#btn[すべて選択/解除] でまとめて入れられます）、#btn[選択したファイルを削除] を押す

フォルダ（📁）も削除でき、その場合は中身ごと削除されます。
設定ファイル管理にはチェックボックスはなく、行ごとの #btn[削除] だけです。

#danger[
  #tsuyo[削除したファイルは元に戻せません。]
  ごみ箱には入らず、その場で消えます。
  現場で使っている地図は、削除する前に必ず控えを取ってください（@subsec-files-backup）。
]

=== ダウンロードする

#tsuyo[ファイル管理の画面には、ダウンロードのボタンはありません。]
別のパソコンから GUI を開いている場合は、次の画面のボタンでダウンロードできます。

#figure(
  stable(
    columns: (auto, auto),
    [*画面*], [*ボタン*],
    [マッピングの完了画面（@sec-mapping）], [#btn[PCDマップをダウンロード]],
    [2D 地図変換の完了画面（@subsec-2dmap-convert）], [#btn[PGM/YAMLマップをダウンロード]],
  ),
  caption: [ダウンロードできる画面],
) <tab-files-download>

経路ファイルや地図一式を持ち出す場合は、ロボット側のパソコンで控えを取ってから運んでください（@subsec-files-backup）。
失敗する場合は @err-download を参照してください。

== 経路ファイルの管理 <subsec-files-wp>

#figure(
  image("img/g_files_wp.png", width: 88%),
  caption: [ウェイポイントファイル管理の画面],
) <im-files-wp>

操作方法はマップ管理と同じです。名前の変更と削除が行えます。

#danger[
  経路ファイル（`.json`）を#tsuyo[テキスト編集で直接書き換えないでください。]
  形式が少しでも崩れると、自律走行の開始時に読み込みに失敗します（@err-wp-json）。
  編集は必ず Map Viewer（@sec-waypoint）から行ってください。
]

== 設定ファイルの管理 <subsec-files-config>

#figure(
  image("img/g_files_config.png", width: 88%),
  caption: [設定ファイル管理の画面],
) <im-files-config>

設定ファイルには 2 種類あり、#tsuyo[ボタンの並びが違うことで見分けられます]。

#figure(
  stable(
    columns: (auto, 1fr, auto),
    [*種類*], [*見分け方*], [*編集ボタン*],
    [地図作成コンフィグ],
    [1 行目が `オプション,指定値,デフォルト値`],
    [#btn[マッピング設定を編集] と #btn[テキスト編集]],
    [シナリオファイル],
    [1 行目が `map_file,waypoint_file,nav_type,interval`],
    [#btn[編集] と #btn[テキスト編集]],
  ),
  caption: [2 種類の設定ファイルの見分け方],
) <tab-files-config-kinds>

#tip[
  地図作成コンフィグは、#btn[マッピング設定を編集] で項目ごとの表として編集するのがおすすめです。
  行の順序が自動で保たれるので、行がずれる心配がありません（@subsec-config-editor）。
]

#note[
  #tsuyo[#btn[編集] ボタンが出ないファイルは、シナリオファイルとして認識されていません。]
  1 行目の見出しが 1 文字でも違うと表形式の編集画面が使えず、
  自律走行の `CSVファイル` の一覧にも現れません（@err-nav-no-csv）。
]

=== テキスト編集

#btn[テキスト編集] を押すと、@im-files-plain の画面でファイルの中身をそのまま編集できます。

#figure(
  image("img/g_edit_plain.png", width: 78%),
  caption: [テキスト編集の画面（地図作成コンフィグ）],
) <im-files-plain>

#danger[
  地図作成コンフィグは、#tsuyo[上から何行目か]で値が読み取られます。
  行の追加・削除・並べ替えを行うと、以降の設定がすべてずれます（@err-csv-order）。
  #tsuyo[書き換えてよいのは、各行の 2 列目（カンマとカンマの間）だけ]です。
]

=== 表形式の編集（シナリオファイル）

シナリオファイルは #btn[編集] を押すと、@im-files-csv の表形式の画面で編集できます。
#tsuyo[書き間違いが起こらないため、こちらの使用をおすすめします。]

#figure(
  image("img/g_edit_csv.png", width: 92%),
  caption: [シナリオファイルの表形式編集画面],
) <im-files-csv>

#figure(
  stable(
    columns: (auto, 1fr),
    [*操作*], [*方法*],
    [地図・経路を選ぶ], [一覧から選択します。実在するファイルだけが並びます],
    [走行モードを選ぶ], [`loc` または `gnss` を選択します（@subsec-nav-mode）],
    [切り替え間隔], [数値［秒］を入力します],
    [行を入れ替える], [左端の「≡」を上下にドラッグします],
    [行を追加する], [#btn[行を追加] を押します],
    [行を削除する], [その行の #btn[削除] を押します。#tsuyo[確認なしで即座に消えます]],
    [保存する], [#btn[保存] を押します。押すまで変更は反映されません],
  ),
  caption: [シナリオ編集画面の操作],
) <tab-files-csv-ops>

#warn[
  #tsuyo[#btn[保存] を押さずにタブを閉じると、編集内容は失われます。]
]

=== 新しい設定ファイルを作る

画面下部の「新規CSVファイル作成」で、作る形式（マッピング用パラメータ設定 / マルチマップ走行シナリオ）を選んでから、
ファイル名を入れて #btn[作成] を押します。
見出しや雛形は自動で入ります。詳しくは @subsec-config-new を参照してください。

== rosbag の補助ツール <subsec-files-bagtools>

#note[
  1.1.0 では、メイン画面の #btn[マッピング] から「filter」と「sync」のボタンがなくなりました。
  ボタンは p2o・lio_raw・pcd2pgm の 3 つだけです。
  トピック同期（sync）の機能は削除されています。
]

rosbag の中身（トピック・件数・周波数・座標系）は、マッピングの「ROS Bag 処理設定」画面で確かめられます（@subsec-mapping-check）。

ROS Bag フィルタ（必要なトピックだけを取り出して別の rosbag を作る機能）は、ボタンはありませんが、
ブラウザで `http://<ロボット側パソコンのIPアドレス>:5050/browse_rosbag` を開くと使えます。

#fstep(1, [rosbag を選ぶ], [
  一覧から rosbag のフォルダの行をクリックし、#btn[ディレクトリを選択 (<名前>)] を押します。
])
#fstep(2, [残すトピックを選ぶ], [
  rosbag に含まれるトピックの一覧が、すべてチェックが入った状態で表示されます。
  #tsuyo[残したいものにだけ]チェックを残してください。
  地図作成に必要なトピックは @tab-bag-topics のとおりです。
])
#fstep(3, [出力名を入れて実行する], [
  「出力ファイル/マップ名:」の初期値は、#tsuyo[元の rosbag と同じ名前]です。
  #tsuyo[必ず別の名前に変えてください]（例：末尾に `_filtered` を付ける）。
  結果は #path[rosbag/\<出力名\>/] に保存され、完了後は zip でダウンロードできます。
])

#danger[
  出力名が元の rosbag と同じままだと、#tsuyo[元の rosbag を消してから書き込む]ため、元のデータが失われるおそれがあります。
  実行する前に、元の rosbag の控えを取ってください。
  現場での再走行はやり直しが効きません。
]

== PCD から PGM への変換画面 <subsec-files-pcd2pgm>

2D 地図への変換（@sec-2d-map）は、この画面から実行します。
#tsuyo[必ず、変換元の PCD ファイルを選んでから]この画面を開いてください。

#fstep(1, [PCD ファイルを選ぶ], [
  #btn[マッピング] → #btn[pcd2pgm] を押すと @im-files-browse-pcd の一覧が出ます。

  #figure(
    image("img/g_browse_pcd.png", width: 78%),
    caption: [PCD ファイルの選択画面],
  ) <im-files-browse-pcd>
])
#fstep(2, [経路ファイルを選ぶ（任意）], [
  経路を指定すると、その周囲が#tsuyo[通行可能な領域]として地図に書き込まれます。
  指定しない場合は、点群だけから地図が作られます。

  #figure(
    image("img/g_browse_wp.png", width: 78%),
    caption: [ウェイポイントファイルの選択画面],
  ) <im-files-browse-wp>
])
#fstep(3, [出力名と設定ファイルを指定して実行する], [
  @im-files-pcd2pgm の画面で、出力する 2D 地図の名前を入力します。
  #tsuyo[3D 点群地図と同じ名前]にしてください。

  #figure(
    image("img/g_pcd2pgm_form.png", width: 78%),
    caption: [PCD to PGM 変換の設定画面],
  ) <im-files-pcd2pgm>

  使う地図作成コンフィグは「パラメータ設定ファイル (CSV)」で選び、
  その場で直すこともできます（@subsec-2dmap-convert）。
])

#warn[
  この画面を#tsuyo[直接 URL から開く]と、
  白い画面に `Internal Server Error` とだけ表示されます。
  必ずメイン画面のボタンからたどってください（@err-pcd2pgm-500）。
]

== 控え（バックアップ）の取り方 <subsec-files-backup>

#danger[
  地図と経路は#tsuyo[現場で走行しなければ作り直せません]。
  パソコンの故障や誤削除に備えて、定期的に別の場所へコピーしてください。
]

1 つの現場のデータをまとめて控える場合は、次のコマンドを実行します。
`<地図名>` と保存先は、実際のものに置き換えてください。

#terminal[```bash
cd ~/colcon_ws/src/hokuyo_navigation2/hokuyo_navigation2
NAME=<地図名>
DEST=/media/$USER/<USBメモリ名>/hokuyo_backup
mkdir -p "$DEST"
cp map/$NAME.pcd map/$NAME.pgm map/$NAME.yaml "$DEST"/
cp waypoints/$NAME.json "$DEST"/
cp -r data/$NAME "$DEST"/
```]

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*対象*], [*優先度*], [*理由*],
    [#path[map/]], [必須], [地図そのもの],
    [#path[waypoints/]], [必須], [経路そのもの],
    [#path[data/\<地図名\>/]], [必須], [初期位置。無いと走行開始位置がずれます],
    [#path[config/]], [推奨], [調整したパラメータ。作り直しの手間が省けます],
    [#path[rosbag/]], [推奨], [地図を作り直せる元データ。容量が大きい],
    [#path[gnss_log/]], [任意], [GNSS 品質の記録。原因調査に使います],
  ),
  caption: [控えを取る対象と優先度],
) <tab-files-backup>

#tip[
  控えを戻すときは、上記の逆にコピーしたあと、
  #tsuyo[必ずパッケージを作り直してください。]
  作り直さないと、GUI の一覧に地図が現れないことがあります（@err-map-notlisted）。

  #terminal[```bash
cd ~/colcon_ws
colcon build --symlink-install --packages-select hokuyo_navigation2
```]
]

== うまくいかないときは <subsec-files-trouble>

#figure(
  stable(
    columns: (1fr, auto),
    [*症状*], [*参照先*],
    [ファイル一覧が空で「ディレクトリが見つかりません」と出る], [@err-dir-notfound],
    [ボタンを押しても「選択されていません」と出る], [@err-noselect],
    [「既に存在します」と出て作成・改名できない], [@err-file-exists],
    [「拡張子の変更はできません」と出る], [@err-ext-change],
    [「不正なファイルパスです」と出る], [@err-path-invalid],
    [2D 地図（`.yaml`）が読めないと警告が出る], [@err-yaml-load],
    [経路が Map Viewer に表示されない], [@err-wp-load],
    [ダウンロードできない], [@err-download],
    [変換画面で `Internal Server Error` が出る], [@err-pcd2pgm-500],
    [フィルタで「コア機能がインポートされていません」と出る], [@err-bagfilter-import],
    [rosbag が「サポートされていません」と出る], [@err-bag-format],
    [マッピングの画面に filter・sync のボタンがない], [@subsec-files-bagtools],
    [名前を変えたら、自律走行で 2D 地図が読み込めない], [@subsec-files-map],
  ),
  caption: [ファイル管理でよくある症状],
) <tab-files-trouble>

#pagebreak()
