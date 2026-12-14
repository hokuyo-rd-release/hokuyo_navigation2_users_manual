#import "utils.typ": *

= パッケージリファレンス <sec-appendix-packages>

本付録では、`hokuyo_navigation2` を構成する各リポジトリの詳細をまとめます。
通常の操作では読む必要はありませんが、
トラブルの原因を深く調べたい場合や、システムを拡張したい場合に参照してください。

#note[
  各リポジトリは Git のサブモジュールとして親リポジトリにまとめられています。
  親リポジトリを `--recursive` 付きでクローンすれば、すべてが一度に取得されます。
  取得に失敗した場合は @err-submodule を参照してください。
]

== リポジトリ一覧 <subsec-pkg-list>

親リポジトリ #tsuyo[`Hokuyo-aut/hokuyo_navigation2`] に、
@tab-pkg-submodules の 12 個のリポジトリがサブモジュールとして登録されています。
#tsuyo[ブランチが指定されているものは、そのブランチが取得されます。]

#figure(
  stable(
    columns: (auto, auto, auto),
    [*フォルダ名*], [*取得元*], [*ブランチ*],
    [`hokuyo_navigation2`], [`hokuyo-rd-release/hokuyo_navigation2`], [`jazzy`],
    [`hokuyo_navigation2_gui`], [`hokuyo-rd-release/hokuyo_navigation2_gui`], [既定],
    [`vizanti`], [`hokuyo-rd-release/vizanti`], [`release`],
    [`rosbridge_suite`], [`hokuyo-rd-release/rosbridge_suite`], [`jazzy`],
    [`hokuyo_slam_ros2`], [`hokuyo-rd-release/hokuyo_slam_ros2`], [既定],
    [`simple_fastlio_localization_ros2`], [`hokuyo-rd/simple_fastlio_localization_ros2`], [`release`],
    [`fix2xyz_packages_ros2`], [`hokuyo-rd-release/fix2xyz_packages_ros2`], [既定],
    [`lio_nav2_bringup`], [`hokuyo-rd-release/lio_nav2_bringup`], [`release`],
    [`waypoint_manager`], [`hokuyo-rd-release/waypoint_manager`], [既定],
    [`jsk_visualization`], [`hokuyo-rd-release/jsk_visualization`], [`jazzy`],
    [`nmea_msgs`], [`hokuyo-rd-release/nmea_msgs`], [`ros2`],
    [`doc/hokuyo_navigation2_`\ `users_manual`],
    [`hokuyo-rd-release/hokuyo_navigation2_users_manual`], [既定],
  ),
  caption: [サブモジュールとして登録されているリポジトリ],
) <tab-pkg-submodules>

#note[
  #dist-humble を使う場合、親リポジトリは `release` ブランチを取得します。
  そのときサブモジュールのブランチ指定も `release` 側の内容になります。
  上表は本書の #dist-jazzy 側（`jazzy` ブランチ）の登録内容です。
]

親リポジトリの外で、個別に導入するものが 2 つあります。

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*名前*], [*取得元*], [*役割*],
    [`hokuyo_rsf`], [`Hokuyo-aut/hokuyo_rsf`],
    [RSF-X001 センサのドライバ。点群・IMU・GNSS・LIO を配信する。
     #tsuyo[これが無いとセンサからデータが取得できません]],
    [`icart_mini_driver_ros2`], [`hokuyo-rd-release/icart_mini_driver_ros2`],
    [サンプルのモータドライバ。`yp-spur` に依存します。
     別のモータドライバを使う場合は不要です（@subsec-setup-userdriver）],
  ),
  caption: [親リポジトリ外で導入するもの],
) <tab-pkg-external-repos>

=== サブモジュールの状態を確認する

#terminal[```bash
cd ~/colcon_ws/src/hokuyo_navigation2
git submodule status
```]

#console(title: "正常な場合の表示")[```
 a1b2c3d4... fix2xyz_packages_ros2 (heads/main)
 e5f6a7b8... hokuyo_navigation2 (heads/jazzy)
 ...
```]

#warn[
  行の先頭に `-`（マイナス）が付いているものは、
  #tsuyo[まだ取得されていません]。次のコマンドで取得してください。

  #terminal[```bash
git submodule update --init --recursive
```]
]

=== どのリポジトリがどの工程で使われるか

#figure(
  stable(
    columns: (auto, 1fr),
    [*工程*], [*主に動くリポジトリ*],
    [GUI の操作], [`hokuyo_navigation2_gui`、`vizanti`、`rosbridge_suite`],
    [データ取得], [`hokuyo_rsf`、`vizanti`、`icart_mini_driver_ros2`],
    [マッピング（p2o）], [`hokuyo_slam_ros2`、`hokuyo_navigation2`、`fix2xyz_packages_ros2`],
    [マッピング（lio_raw）], [`hokuyo_navigation2`],
    [2D 地図変換], [`hokuyo_navigation2`],
    [経路設計], [`hokuyo_navigation2_gui`（Map Viewer）],
    [自律走行（loc）],
    [`simple_fastlio_localization_ros2`、`lio_nav2_bringup`、`waypoint_manager`、
     `jsk_visualization`],
    [自律走行（gnss）],
    [`hokuyo_rsf`、`fix2xyz_packages_ros2`、`lio_nav2_bringup`、`waypoint_manager`、
     `jsk_visualization`],
  ),
  caption: [工程ごとに動くリポジトリ],
) <tab-pkg-by-stage>

#tip[
  エラーが出た工程が分かれば、
  この表から#tsuyo[疑うべきリポジトリ]を絞り込めます。
  たとえば `loc` モードでだけ走行できない場合は、
  `simple_fastlio_localization_ros2` の周辺が原因である可能性が高くなります。
]

== hokuyo_navigation2（本体） <subsec-pkg-core>

システム全体の中心となるパッケージです。
GUI から呼ばれるシェルスクリプト、Launch ファイル、設定ファイル、
および地図・経路・rosbag の保存場所を持ちます。

/ リポジトリ: `hokuyo-rd-release/hokuyo_navigation2`（ブランチ `release`）

=== ROS 2 ノード

#figure(
  stable(
    columns: (auto, 1fr),
    [*ノード*], [*役割*],
    [`gnss_lio_debug`],
    [GNSS の精度、自己位置の種類、LIO の更新頻度を RViz2 の画面に
     文字として重ねて表示します。色で状態を表します（@tab-gnss-color 〜 @tab-lio-color）],

    [`cmdvel_stopper`],
    [速度指令を中継する安全機能ノード。停止指令を受けたら速度をゼロに、
     減速指令を受けたら速度を制限してからモータドライバへ渡します。
     経路の属性による停止（`/wizurg/stop_cmd_vel`）と、
     障害物による停止（`/wizurg/obstacle_stop_cmd_vel`）は別々に受け取り、どちらかが来ていれば止めます],

    [`obstacle_monitor`],
    [3D 点群で経路の前方の障害物を調べ、ふさがれている間は `cmdvel_stopper` に停止指令を出します。
     設定は #path[config/obstacle_monitor.yaml]（@sec-obstacle）],

    [`odom_to_tf`],
    [オドメトリのメッセージから TF を作って配信します。
     GNSS 切り替えモードで `map` → `base_link` を作るために使われます],

    [`pointcloud_transform_for_loc`],
    [自己位置推定用に点群を座標変換します。
     `simple_fastlio_localization` の入力を作るために使われます],
  ),
  caption: [`hokuyo_navigation2` のノード],
) <tab-pkg-core-nodes>

このほか、RViz2 のパネル `hokuyo_navigation2/WaypointStart`（画面上の名前は `Waypoint Start`）を提供します。
`wait` 地点の開始と、走行の一時停止・再開を行うボタンです（@subsec-nav-pause）。
自律走行で開く RViz2 の設定（#path[rviz/nav2_view.rviz]）に組み込まれています。

=== 主なスクリプト

#figure(
  stable(
    columns: (auto, 1fr),
    [*スクリプト*], [*役割*],
    [`scripts/start_server.sh`], [GUI サーバと Vizanti サーバを起動します],
    [`scripts/stop_server.sh`], [上記のサーバを停止します],
    [`scripts/start_getting_rosbag.sh`], [データ取得モードを開始します],
    [`scripts/start_mapping.sh`], [マッピング（`p2o` / `lio_raw` / `pcd2pgm`）を振り分けて起動します],
    [`scripts/start_navigation.sh`], [自律走行（単一／マルチ）を振り分けて起動します],
    [`scripts/setup_ros_env.sh`], [ワークスペースの位置を自動判定し、ROS 2 環境を読み込みます],
    [`scripts/coordinator.sh`], [GUI を使わず、端末のメニューから操作するための統合スクリプト],
    [`scripts/mapping/hokuyo_slam.bash`], [`p2o` による 3D 地図作成の本体処理],
    [`scripts/mapping/lio_raw.bash`], [`lio_raw` による 3D 地図作成の本体処理],
    [`scripts/mapping/pcd2pgm.bash`], [3D 点群地図を 2D 占有格子地図に変換する処理],
    [`scripts/navigation/nav_common.sh`], [走行スクリプトの共通関数（設定読み込み、初期位置、起動処理）],
    [`scripts/navigation/nav_single_map.sh`], [単一マップ走行],
    [`scripts/navigation/nav_multi_map.sh`], [マルチマップ走行],
    [`scripts/ctrl/web_kill_all_rosnode.sh`], [GUI の #btn[ロボット停止] から呼ばれる緊急停止],
    [`scripts/ctrl/multi_map_kill.sh`], [マルチマップ走行の地図切り替え時にノードを終了します],
  ),
  caption: [`hokuyo_navigation2` の主なスクリプト],
) <tab-pkg-core-scripts>

#warn[
  本パッケージはサンプルとして、モータドライバに `icart_mini_driver_ros2` を使う構成になっています。
  別のモータドライバを使用する場合は、
  #path[scripts/navigation/nav_common.sh] の `launch_motor_driver` 関数を
  ご使用のドライバの起動コマンドに書き換え、
  `hokuyo_navigation2` を再ビルドしてください。
]

=== 端末から操作する（coordinator）

GUI を使わずに、端末のメニューから操作することもできます。
#tsuyo[ただし、経路の編集機能はありません。]経路の編集は GUI の Map Viewer で行ってください。

#terminal[```bash
ros2 run hokuyo_navigation2 coordinator.sh
```]

#figure(
  image("img/repo_coordinator.png", width: 55%),
  caption: [`coordinator.sh` のメニュー画面],
) <im-coordinator>

選択できる項目は、`start_get_rosbag`（データ取得）、
`start_mapping`（地図作成・2D 変換）、`start_navigation`（自律走行）の 3 つです。

== hokuyo_navigation2_gui（GUI） <subsec-pkg-gui>

ブラウザ用の操作画面を提供する Flask 製のサーバです。
ボタン操作を受け取り、本体パッケージのシェルスクリプトを実行します。

/ リポジトリ: `hokuyo-rd-release/hokuyo_navigation2_gui`
/ 待ち受けポート: 5050（TCP）
/ 起動確認: 端末に `Flask Server starting at http://0.0.0.0:5050` と表示されること

#figure(
  stable(
    columns: (auto, 1fr),
    [*画面*], [*役割*],
    [メイン画面], [各機能への入口。現在のモードを表示します],
    [マッピング], [`p2o` / `lio_raw` / `pcd2pgm` の選択と実行],
    [自律走行], [走行モード・地図・経路の選択と実行（安全確認のチェック欄付き）],
    [ファイル管理], [地図・経路・設定ファイルの閲覧、名前変更、削除],
    [Map Viewer], [3D/2D 地図と経路の表示、経路の編集],
    [障害物検出設定], [障害物で止まる範囲を、ロボットの 3D モデルの上で設定（@subsec-obs-gui）],
    [CSV エディタ], [マルチマップ走行のシナリオを表形式で編集],
    [テキストエディタ], [設定ファイルを文字として直接編集],
  ),
  caption: [GUI が提供する画面],
) <tab-pkg-gui-pages>

#note[
  GUI は #tsuyo[完了の目印となるファイル]を監視することで、
  マッピングなどの長い処理の終了を検知しています。
  そのため、処理を実行している端末側が異常終了すると、
  ブラウザは「処理中」の表示のまま止まります（@err-mapping-stuck）。
  ブラウザが止まって見えるときは、必ず端末側を確認してください。
]

=== 依存する Python パッケージ

#terminal[```bash
pip3 install flask flask-sockets gevent gevent-websocket websockets pyyaml
```]

== vizanti（ブラウザ上の可視化ツール） <subsec-pkg-vizanti>

ブラウザ上で ROS 2 のトピックを表示・操作するツールです。
本システムでは主に、#tsuyo[rosbag の記録]と
#tsuyo[バーチャルジョイスティックによる手動操作]に使用します。

/ リポジトリ: `hokuyo-rd-release/vizanti`（ブランチ `ATC_2025`）
/ 使用ポート: 5000, 5001（TCP）
/ 起動コマンド: `ros2 launch vizanti_server vizanti_server.launch.py`

#figure(
  stable(
    columns: (auto, 1fr),
    [*機能*], [*本書での使われ方*],
    [Bag Recorder], [センサデータを rosbag として記録する（@subsubsec-vizanti-bag）],
    [Teleop Joystick], [ロボットを手動で走らせる（@subsubsec-vizanti-teleop）],
    [Pose Tracker], [走行中の軌跡を表示し、LIO が動いているか確認する],
    [TF], [座標系の名前と親子関係を確認する（@subsubsec-vizanti-tf）],
    [Global Settings], [表示の基準フレームを決める（@subsubsec-vizanti-fixedframe）],
  ),
  caption: [本システムで使う Vizanti の機能],
) <tab-pkg-vizanti>

Vizanti には、上記のほかにも多数のウィジェットが用意されています。
@tab-pkg-vizanti-all に、＋ ボタンの「By Type」タブに並ぶものを示します。
#tsuyo[本システムの運用で必要なのは @tab-pkg-vizanti の 5 つだけ]で、
その他は追加しても構いませんが、動作の保証対象外です。

#figure(
  stable(
    columns: (auto, 1fr),
    [*ウィジェット*], [*内容*],
    [Grid], [基準フレームの原点を中心とした方眼],
    [TF], [座標系（フレーム）の階層],
    [Robot Model], [ロボットの見た目を表す画像],
    [Parameter Reconfigure], [ノードのパラメータを表示・編集する],
    [Bag Recorder], [rosbag を記録する],
    [Node Manager], [ノードを起動・停止する],
    [Folder], [ウィジェットをまとめる],
    [Topic Inspector], [トピックの中身を文字列で表示する],
    [Teleop Joystick], [`geometry_msgs/Twist` で速度指令を送る],
    [2D Pose Estimate], [初期位置（`initialpose`）を送る],
    [2D Nav Goal], [目標位置（`PoseStamped`）を送る],
    [Waypoint Mission], [経由点の列を送る],
    [Area Mission], [走行させたい領域を指定する],
    [Button], [任意のトピックを送るボタンを置く],
    [Pose Tracker], [`Odometry` の軌跡を矢印で描く],
    [Point Cloud], [点群を表示する#tsuyo[（本システムの点群には非対応）]。@err-viz-pointcloud],
    [Laser Scan], [2D の `LaserScan` を表示する],
    [Map / Grid Cells], [占有格子地図（`OccupancyGrid`）やセル集合を表示する],
    [Path / Pose / Pose Array], [経路や姿勢を表示する],
    [Marker Array], [`visualization_msgs` のマーカを表示する],
    [Satelite Tiles], [`NavSatFix` の位置に衛星写真を重ねる],
    [Compressed Image], [カメラ画像を表示する],
    [Attitude Indicator / Speedometer / Altimeter], [IMU・速度・高度の計器表示],
    [Battery / Temperature / Range], [各種センサの数値表示],
    [Rosbridge Client], [別の rosbridge サーバへの接続を追加する],
  ),
  caption: [Vizanti のウィジェット一覧（「By Type」タブ）],
) <tab-pkg-vizanti-all>

== rosbridge_suite（ブラウザと ROS の橋渡し） <subsec-pkg-rosbridge>

WebSocket を使って、ブラウザから ROS 2 のトピックを読み書きできるようにする中継役です。
`vizanti` が内部で使用します。利用者が直接操作することはありません。

/ リポジトリ: `hokuyo-rd-release/rosbridge_suite`（ブランチ `jazzy`）
/ 使用ポート: 9090（TCP）

#warn[
  #tsuyo[このパッケージは、使用する ROS ディストリビューションに合った
  ブランチを使ってください。]
  #dist-jazzy では `jazzy`、#dist-humble では `humble` です。\
  合っていないブランチのままビルドすると、`rosapi` ノードが起動直後に停止し、
  Vizanti のトピック一覧がすべて空になります。
  こうなると rosbag の記録もジョイスティックの設定もできません。
  症状と直し方は @err-vizanti-rosapi を参照してください。
]

#note[
  Vizanti の端末に
  `WebSocketClosedError: Tried to write to a closed websocket`
  という警告が繰り返し出ることがありますが、
  これはブラウザのタブを閉じたときに出る#tsuyo[正常な警告]です。対処は不要です。
]

== hokuyo_slam_ros2（3D SLAM） <subsec-pkg-slam>

3D 点群地図を作るための中核となるライブラリと実行ファイルを提供します。
グラフ最適化アルゴリズム `p2o` を実装しています。

/ リポジトリ: `hokuyo-rd-release/hokuyo_slam_ros2`
/ 依存: PCL 1.14、PROJ 9.4、Eigen3、C++14

#figure(
  stable(
    columns: (auto, 1fr),
    [*実行ファイル*], [*役割*],
    [`run_p2o`], [位置のグラフを最適化し、ゆがみの少ない軌跡を求めます],
    [`rearrange_pointcloud`], [最適化後の軌跡に沿って点群を並べ直し、
     3D 点群地図と経路の下書きを出力します],
  ),
  caption: [`hokuyo_slam_ros2` の実行ファイル],
) <tab-pkg-slam>

#danger[
  このパッケージは #tsuyo[`colcon build` では作られません]。
  `cmake` を使って個別にビルドする必要があります。
  ビルドを忘れると、マッピング実行時に
  「エラー: 'run_p2o' 実行ファイルが見つかりませんでした。」と表示されます（@err-no-runp2o）。

  #terminal[```bash
cd ~/colcon_ws/src/hokuyo_navigation2/hokuyo_slam_ros2
export CMAKE_PREFIX_PATH=$CMAKE_PREFIX_PATH:/opt/pcl
mkdir -p build
cmake -Bbuild . && cmake --build build
```]
]

== simple_fastlio_localization（自己位置推定） <subsec-pkg-loc>

作成済みの 3D 点群地図と、現在センサが見ている点群を照合し、
地図上での自分の位置を求めます。`loc` モードの走行で使われます。

/ リポジトリ: `hokuyo-rd/simple_fastlio_localization_ros2`（ブランチ `release`）
/ ノード: `localization_node`

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*パラメータ*], [*本システムでの値*], [*意味*],
    [`map_file`], [`map/<地図名>.pcd`], [照合に使う 3D 点群地図（必須）],
    [`initial_pose`], [`data/<地図名>/init_pose.txt` の値], [初期位置と姿勢],
    [`frames_accumulate`], [4], [照合のために貯める点群のフレーム数],
    [`publish_2d_pose`], [true], [Nav2 用に `map` → `odom` の変換を配信する],
    [`visualize_registration_result`], [true], [照合の成否に応じて点群の色を変える],
    [`enable_lio_only_update`], [true], [照合が行われない間も LIO で位置を更新し続ける],
    [`asynchronous_registration`], [false], [非同期照合。処理が重くなるため無効を推奨],
  ),
  caption: [`localization_node` の主なパラメータ],
) <tab-pkg-loc-params>

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*トピック*], [*方向*], [*内容*],
    [`/Odometry`], [入力], [LIO のオドメトリ（本システムでは `/rsf/lio_imu_rate_odom`）],
    [`/cloud_registered`], [入力], [LIO 座標系の点群（本システムでは `/rsf/aligned`）],
    [`/estimated_pose`], [出力], [地図座標系での推定位置],
    [`/map_cloud`], [出力], [読み込んだ 3D 点群地図],
    [`/tf`], [出力], [`map` → `odom` の座標変換],
    [`/localization/registration_converged`], [出力],
    [地図との照合が成功したか（照合のたびに出す）。`waypoint_manager` が自己位置を見失ったことの判定に使う],
  ),
  caption: [`localization_node` の主なトピック],
) <tab-pkg-loc-topics>

== lio_nav2_bringup（Nav2 の起動設定） <subsec-pkg-nav2>

ROS 2 の自律走行スタック Nav2 を、本システムの構成で動かすための起動設定一式です。
標準の Nav2 から `amcl`（2D の自己位置推定）を取り除き、
代わりに `simple_fastlio_localization` の結果を使う構成になっています。

/ リポジトリ: `hokuyo-rd-release/lio_nav2_bringup`（ブランチ `release`）
/ 起動ファイル: `navigation_launch.py`

#figure(
  stable(
    columns: (auto, 1fr),
    [*前提条件*], [*内容*],
    [地図の原点], [2D 地図と 3D 地図の原点が一致していること],
    [`map` → `lio_odom`], [3 次元での位置姿勢],
    [`map` → `odom`], [上記を平面に投影したもの（Nav2 が使用）],
    [`base_link`], [ロボット本体の基準点。RSF（`yvt`）までの取り付け位置は URDF に書く（@subsec-obs-mount）],
    [オドメトリ], [#tsuyo[LIO のみ]。車輪オドメトリは使用しません（@subsec-tf）],
  ),
  caption: [`lio_nav2_bringup` の前提となる座標系],
) <tab-pkg-nav2-frames>

本システムでは、走行モードに応じて 2 つのパラメータファイルを使い分けます。

#figure(
  stable(
    columns: (auto, 1fr),
    [*走行モード*], [*パラメータファイル*],
    [`loc`（LIO）], [`config/nav2/nav2_params.yaml`],
    [`gnss`（GNSS 切り替え）], [`config/nav2/nav2_gnss_switch_params.yaml`],
  ),
  caption: [走行モードとパラメータファイル],
) <tab-pkg-nav2-params>

== waypoint_manager（経路の追従） <subsec-pkg-wp>

経路ファイル（`.json`）を読み込み、Nav2 に目標地点を 1 つずつ送るノードです。

/ リポジトリ: `hokuyo-rd-release/waypoint_manager`
/ 実行: `ros2 run waypoint_manager waypoint_manager <経路名>.json [--once]`

#note[
  `--once` を付けると、最後の地点で終了します。付けない場合は先頭に戻って周回します。\
  本システムでは、#tsuyo[単一マップ走行では周回、マルチマップ走行では `--once`]
  で実行されます。マルチマップでは各地図を 1 周したら次の地図へ進むためです。
]

`waypoint_manager` のすべてのパラメータを @tab-pkg-wp-params に示します。
よく調整するものは @tab-nav-recovery-params にもまとめています。

#figure(
  stable(
    columns: (38%, 14%, 1fr),
    [*パラメータ*], [*既定値*], [*意味*],
    table.cell(colspan: 3)[*基本*],
    [`use_gnss_switch`], [`False`], [`gnss` モードで走る（GNSS/LIO の切り替えが安定するまで初期化動作をする）。走行スクリプトが走行モードに合わせて設定します],
    [`xy_goal_tolerance`], [0.25], [到着判定の距離許容誤差の既定値 [m]（地点に `xy_tolerance` が無いとき）],
    [`yaw_goal_tolerance`], [0.25], [到着判定の角度許容誤差の既定値 [rad]],
    [`waypoint_timeout`], [0.0], [1 つの地点にかけられる時間 [s]。超えたらその地点を飛ばす。0 なら無制限],
    [`cmd_vel_topic`], [`/cmd_vel`], [初期化動作などで使う速度指令のトピック名（本システムでは `wizurg/cmd_vel`）],
    [`original_speed`], [0.56], [`normal` 属性で復帰する速度 [m/s]],
    [`nav2_ready_node`], [`bt_navigator`], [目標を送る前に active になったことを確かめる Nav2 のノード],
    [`nav2_ready_timeout`], [20.0], [上のノードが active になるのを待つ時間 [s]。0 以下なら待ち続ける],
    [`goal_reject_retries`], [5], [目標を拒否されたときに送り直す回数],
    [`goal_retry_interval`], [2.0], [送り直すまでの間隔 [s]],

    table.cell(colspan: 3)[*初期化動作（`gnss` モード）*],
    [`initialize_mode`], [`avoid`], [`avoid`：点群を見て障害物を避けながら進む / `straight`：直進のみ（従来の動作）],
    [`initialize_cmd_vel_linear_x`], [0.3], [初期化動作の並進速度（`avoid` では最高速度）[m/s]],
    [`initialize_radius`], [3.0], [`straight` で旋回を使うときの旋回半径 [m]],
    [`initialize_max_angular`], [0.4], [初期化動作の最大角速度 [rad/s]],
    [`initialize_cloud_topic`], [右欄], [`avoid` で使う 3D 点群。既定値は `/hokuyo3d/hokuyo_cloud2`],
    [`initialize_base_frame`], [`base_link`], [点群を直す先の座標系],
    [`initialize_side_margin`], [0.4], [障害物から左右に空ける幅 [m]。通れないときは半分、0.05 m と減らす],
    [`initialize_stop_distance`], [0.6], [前方の空きがこれ未満の向きには進まない [m]（車体前端から）],
    [`initialize_slow_distance`], [2.0], [前方の空きがこれ未満なら減速し、空いた向きへ早めに避ける [m]],
    [`initialize_footprint`], [右欄], [車体の後端 x・前端 x・半幅 [m]（`base_link` 基準）。既定値は `[-0.535, 0.195, 0.29]`],
    [`initialize_odom_topic`], [右欄], [初期化中の自己位置を取る LIO のオドメトリ。既定値は `/rsf/lio_imu_rate_odom`],
    [`initialize_memory_frame`], [`map`], [オドメトリが届かないときに使う座標系],
    [`initialize_memory_time`], [10.0], [見えなくなった（真横・後ろの）点を覚えておく時間 [s]],
    [`initialize_ground_z`], [-0.068], [床の高さ [m]（`base_link` 基準）],
    [`initialize_min_obstacle_height` \ `initialize_max_obstacle_height`], [0.10 / 1.5], [障害物とする点の床からの高さ [m]],
    [`initialize_min_range` \ `initialize_max_range`], [0.3 / 6.0], [障害物とする点のセンサからの水平距離 [m]],
    [`initialize_clear_costmaps`], [`True`], [初期化が終わったら、障害物の記録と Nav2 の障害物地図を消してから走り出す],
    [`initialize_smooth_handover`], [`False`], [初期化の完了から自律走行に移るまでの待ちを最小限にする。`False` なら消去の完了と障害物地図の更新を待つ],
    [`initialize_handover_drive`], [`False`], [Nav2 が目標を受け付けるまでも、初期化動作の指令を出し続ける],
    [`initialize_escape_costmap`], [`True`], [初期化が終わったら、Nav2 の障害物地図の上で動けない位置か確かめ、そうなら抜け出す],
    [`initialize_costmap_topic`], [右欄], [抜け出しの判定に使う障害物地図。既定値は `/global_costmap/costmap`],
    [`initialize_costmap_wait`], [5.0], [消去後の障害物地図が届くのを待つ時間 [s]],
    [`initialize_footprint_padding`], [0.1], [Nav2 の `footprint_padding` と同じ値にする [m]],
    [`initialize_escape_speed`], [0.15], [抜け出すときの速度 [m/s]],
    [`initialize_escape_max_distance`], [3.0], [抜け出すときに最も遠くまで進む距離 [m]],

    table.cell(colspan: 3)[*走行中の復旧*],
    [`recovery_enable`], [`True`], [走行中に自己位置を見失ったとき・スタックしたときに復旧する],
    [`lost_recovery_in_gnss_mode`], [`False`], [`gnss` モードでも、自己位置を見失ったときの復旧をする（スタックの復旧は既定で行う）],
    [`recovery_in_localization_mode`], [`False`], [`loc` モードでも復旧（見失ったとき・スタックしたとき）と、起動時の抜け出しをする],
    [`good_odom_types`], [右欄], [`gnss` モード：自己位置の種類がこれ以外なら見失ったとする。既定値は `GNSS (switch)` と `LIO (switch)`],
    [`lost_hold_time` \ `recovered_hold_time`], [2.0 / 2.0], [`gnss` モード：上の状態がこの時間続いたら見失った / 戻ったとする [s]],
    [`loc_converged_topic`], [右欄], [`loc` モード：地図との照合が成功したかのトピック。既定値は `/localization/registration_converged`],
    [`loc_lost_count` \ `loc_recovered_count`], [3 / 2], [`loc` モード：照合がこの回数続けて失敗 / 成功したら見失った / 戻ったとする],
    [`relocalize_motion`], [`auto`], [見失っている間の動き。`avoid`：障害物を避けて進む / `stop`：止まって待つ / `auto`：`gnss` は `avoid`、`loc` は `stop`],
    [`relocalize_timeout`], [60.0], [`avoid` で進む時間の上限 [s]。過ぎたら止まって待つ],
    [`stuck_time` \ `stuck_distance`], [30.0 / 0.3], [この時間のあいだ、目指す地点にこの距離以上近づかなければスタックとする [s] / [m]],
    [`stuck_max_retries`], [3], [同じ地点で抜け出しを試す回数。超えたら障害物地図の消去と目標の送り直しだけ],
    [`recovery_backoff`], [5.0], [抜け出しを諦めたあと、目標を送り直すまで待つ時間 [s]],
  ),
  caption: [`waypoint_manager` のパラメータ],
) <tab-pkg-wp-params>

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*トピック*], [*方向*], [*内容*],
    [`/start_waypoint`], [入力], [`wait` 地点で待機中に受け取ると、次の地点へ進む],
    [`/pause_waypoint`], [入力], [走行中に受け取ると、Nav2 の目標を取り消して一時停止する],
    [`/resume_waypoint`], [入力], [一時停止中に受け取ると、止まる前に目指していた地点へ再開する],
    [`/skip_waypoint`], [入力], [走行中に受け取ると、いま目指している地点を飛ばす],
    [`waiting_waypoint`], [出力], [`wait` で待機中の地点番号（待機していなければ -1）],
    [`paused_waypoint`], [出力], [一時停止中に目指していた地点番号（一時停止していなければ -1）],
    [`/wizurg/obstacle_zone`], [出力], [いま走っている区間の属性と、障害物を調べる範囲の個別設定（@subsec-obs-zone）],
    [`/wizurg/stop_cmd_vel` \ `/wizurg/start_cmd_vel` \ `/wizurg/slow_cmd_vel`], [出力], [`cmdvel_stopper` への停止・再開・減速の指令],
  ),
  caption: [`waypoint_manager` の主なトピック],
) <tab-pkg-wp-topics>

=== 主な動作

+ 経路ファイルから地点と属性を読み込みます。
+ `use_gnss_switch` が有効な場合、自己位置の種類が「LIO (raw)」以外になるまで、
  障害物を避けながらゆっくり前進します（初期化動作、@subsec-nav-recovery）。
+ Nav2 に目標地点を順に送ります。
  到着判定は Nav2 の判定とは別に、地点ごとの許容誤差で独自に行います。
+ 地点を#tsuyo[通り過ぎたことを検知すると、自動的に次の地点へ切り替えます]。
+ 地点の属性（`normal` / `stop` / `slow` / `wait` / `pass_through`）に応じた指令を出します。
  あわせて、いまの区間の属性と個別設定を `obstacle_monitor` に知らせます。
+ 走行中にスタックしたとき・自己位置を見失ったときは、止まって復旧し、
  同じ地点への目標を送り直します（@subsec-nav-recovery）。

== fix2xyz_packages_ros2（座標変換） <subsec-pkg-fix2xyz>

GNSS の緯度・経度と、地図上の直交座標（XYZ）を相互に変換するツールです。

/ リポジトリ: `hokuyo-rd-release/fix2xyz_packages_ros2`

#figure(
  stable(
    columns: (auto, 1fr),
    [*パッケージ／ノード*], [*役割*],
    [`fix2xyz` / `fix2xyz_node`], [緯度経度から地図座標へ変換します],
    [`fix2xyz` / `xyz2fix_node`], [地図座標から緯度経度へ変換します],
    [`fix2xyz` / `fix_odom_to_fix_orient`], [位置に姿勢の情報を付けた独自メッセージを作ります],
    [`fix_msgs`], [`NavSatFix` に姿勢を加えた独自メッセージ `FixWithOrientation` を定義します],
  ),
  caption: [`fix2xyz_packages_ros2` の構成],
) <tab-pkg-fix2xyz>

変換の基準となる緯度経度は、地図ごとに保存された
#path[data/<地図名>/init_lat_lon_alt.txt] の値が使われます。
このファイルが無いと、緯度 35 度・経度 135 度という仮の値が使われるため、
GNSS モードの走行が正しく動きません（@err-init-pose）。

== jsk_visualization（RViz2 の表示プラグイン） <subsec-pkg-jsk>

RViz2 の画面に文字やグラフを重ねて表示するためのプラグイン集です。
本システムでは、`gnss_lio_debug` ノードが出す
GNSS の精度・自己位置の種類・LIO の更新頻度の表示に使われます。

/ リポジトリ: `hokuyo-rd-release/jsk_visualization`

#note[
  このパッケージが無いと、RViz2 の画面に
  @tab-gnss-color 〜 @tab-lio-color の状態表示が出ません。
  走行そのものは可能ですが、#tsuyo[状態を目視で確認できなくなる]ため、
  必ず導入してください。
]

== nmea_msgs（GNSS のメッセージ定義） <subsec-pkg-nmea>

GNSS 受信機が出力する NMEA 文（`Gpgga` など）を ROS 2 で扱うためのメッセージ定義です。
データ取得時に記録するトピック `/gga` がこの型を使用します。

/ リポジトリ: `hokuyo-rd-release/nmea_msgs`（ブランチ `ros2`）

== 親リポジトリ外で導入するもの <subsec-pkg-external>

次の 2 つは親リポジトリのサブモジュールに含まれておらず、個別に導入します。

#figure(
  stable(
    columns: (auto, 1fr),
    [*パッケージ*], [*役割*],
    [`hokuyo_rsf`],
    [RSF センサの ROS 2 ドライバ。点群・IMU・GNSS・LIO のトピックを配信します。
     設定は #path[config/rsf_node_config.yaml] で行います],

    [`icart_mini_driver_ros2`],
    [サンプルのモータドライバ。`yp-spur` に依存します。
     別のロボットを使う場合は、これに代えてご使用のドライバを導入してください],
  ),
  caption: [個別に導入するパッケージ],
) <tab-pkg-external>

#pagebreak()
