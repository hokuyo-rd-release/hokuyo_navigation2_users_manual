#import "utils.typ": *

= 障害物での停止と検出設定 <sec-obstacle>

自律走行中に、経路の上を人や物がふさいだときの動作と、その設定方法を説明します。
この機能は `hokuyo_navigation2` の `obstacle_monitor` ノードが受け持ち、
#tsuyo[自律走行を始めると自動的に動きます]。

#plain[
  経路の前に何かがいたら#tsuyo[止まって待ち]、いなくなったら#tsuyo[元の経路のまま走り出します]。
  渋滞で前の車が動くのを待つのと同じです。\
  基本は「避けずに待つ」です。荷物などを避けて通らせたい区間だけ、
  #tsuyo[迂回]（@subsubsec-obs-avoid）を有効にします。
]

#danger[
  `obstacle_monitor` は、#tsuyo[人や物との接触を防ぐ安全装置ではありません]。
  センサの死角（@subsubsec-obs-blind）や、検出しない範囲（不感帯）では止まりません。
  自律走行中は、オペレータが常にロボットを見守り、
  #tsuyo[危険なときは物理的な非常停止スイッチを押してください]。
]

== 停止のしくみ <subsec-obs-how>

`obstacle_monitor` は、RSF の 3D 点群（`/hokuyo3d/hokuyo_cloud2`）を使って、次の順に判定します。

#v(3pt)
#fstep(1, [障害物の点を取り出す], [
  点群から、#tsuyo[床からの高さが 0.30〜1.5 m の点]だけを障害物とします。
  ロボット自身の車体に当たった点と、センサから水平に 0.3 m 未満・8 m を超える点は除きます。
])
#fstep(2, [地図の上に記録する], [
  障害物の点を、地図上の 0.1 m 四方のマス（セル）に記録します。
  一度見えたセルは、見えなくなってもしばらく覚えておきます（@subsubsec-obs-blind）。
])
#fstep(3, [経路の前方を調べる], [
  Nav2 が作った経路（グローバルプラン）に沿って、
  #tsuyo[前方 2.0 m・左右 0.45 m の帯（検出帯）]の中にあるセルを数えます。
])
#fstep(4, [止める], [
  検出帯の中のセルが #tsuyo[2 個以上]あり、それが 2 回続けて観測されたら、
  `cmdvel_stopper` に停止指令を出します。ロボットはその場で止まります。
])
#fstep(5, [走り出す], [
  検出帯の中のセルがなくなってから 0.1 秒たつと停止を解除し、
  #tsuyo[元の経路のまま]走行を再開します。
])

#note[
  点群が 0.5 秒以上届かないときも、安全のために停止します（状態は `NO_SENSOR`）。
  センサとの通信が切れたまま走り続けないようにするためです。
]

#note[
  止まっている間に Nav2 がその場回転や後退（リカバリ動作）を始めないよう、
  Nav2 側の待ち時間を長めに設定してあります。
  人が通り過ぎるのを待つ程度の停止であれば、走行はそのまま続きます。
]

`obstacle_monitor` の判定結果は、次の 5 種類の状態で表されます。

#figure(
  stable(
    columns: (auto, 1fr),
    [*状態*], [*意味*],
    [`CLEAR`], [検出帯に障害物はありません。走行を続けます],
    [`WAIT_BLOCKED (N cells)`], [検出帯に障害物があり、停止して待っています。`N` は検出したセルの数],
    [`AVOIDING (N cells)`], [止まっている障害物を迂回しています（@subsubsec-obs-avoid）],
    [`PASS_THROUGH`], [`pass_through` 属性の区間を走っています（@subsec-obs-zone）],
    [`NO_SENSOR`], [点群が届いていないため停止しています（@err-obs-nosensor）],
  ),
  caption: [`obstacle_monitor` の状態],
) <tab-obs-status>

=== センサの死角 <subsubsec-obs-blind>

RSF に内蔵された YVT-35LX は、#tsuyo[水平 210°・垂直 -5°〜+35°]の範囲しか見えません。
そのため、次の場所にある物は検出できません。

- #tsuyo[背の低い物の近く]：低い物は、近づくと視野の下側に外れて見えなくなります。
  たとえば高さ 0.4 m の物は、約 2.9 m より近づくと見えません。
- #tsuyo[車体の真横より後ろ]：水平の視野は前方左右 105° までです。

見えなくなっただけでセルを消すと、目の前の低い物を忘れて走り出してしまいます。
そこで `obstacle_monitor` は、セルを次のときにだけ消します。

#figure(
  stable(
    columns: (1fr, auto),
    [*条件*], [*消すまでの時間*],
    [視野の中にあるのに点が出ない（いなくなったことを確認できた）], [1.0 秒],
    [上と同じで、見えていた時間が 0.5 秒未満のセル（歩いている人の跡など）], [0.3 秒],
    [視野の外（死角）に入ったまま], [3.0 秒],
  ),
  caption: [記録したセルを消す条件],
) <tab-obs-forget>

#warn[
  死角のセルを覚えておく時間（`memory_timeout`、3.0 秒）を短くすると、
  #tsuyo[目の前に置かれた低い物を忘れて走り出します]。
  長くすると、障害物が去ってもしばらく止まったままになります。
  変える場合は、実際の障害物で止まり方を確かめてください。
]

== 検出範囲と経路の属性 <subsec-obs-zone>

経路のどこを調べるかは、#tsuyo[経路の属性（`normal` / `slow` / `stop` / `wait` / `pass_through`）ごと]に設定します。
いま走っている区間（到着した地点から次の地点まで）の属性の設定が使われます。
経路を走っていないときは `normal` の設定が使われます。
属性そのものの意味は @subsec-nav-attr を参照してください。

範囲は、経路に沿った 3 種類の帯で決まります。

#figure(
  stable(
    columns: (auto, auto, 1fr),
    [*帯*], [*画面の色*], [*働き*],
    [検出帯], [緑（止まるときは赤）],
    [この中の障害物で#tsuyo[停止]します。経路の前方・後方の長さと、左右の幅で決めます],
    [不感帯], [黄],
    [この中の障害物は#tsuyo[人も含めて無視]します。停止せず、Nav2 も避けません。
     通路に張り出した枝葉など、センサからは人と区別できない物がある区間で使います],
    [costmap 除外], [水色],
    [不感帯の外側のこの幅は、Nav2 の局所的な障害物地図（local_costmap）に入れません。
     停止の判定には使います。経路のすぐ脇の枝葉で Nav2 が動けなくなるのを防ぎます],
  ),
  caption: [検出範囲を決める 3 種類の帯],
) <tab-obs-bands>

属性ごとの既定値は @tab-obs-zone-default のとおりです。
#tsuyo[`pass_through` だけが、左側を不感帯にしています]。
左側に張り出した枝葉は無視し、右側から来る人では止まる、という設定です。

#figure(
  stable(
    columns: (auto, 1fr, auto, auto),
    [*項目*], [*意味*], [*`normal`*], [*`pass_through`*],
    [`stop_distance`], [検出帯の前方の長さ [m]（経路に沿って）], [2.0], [2.0],
    [`stop_distance_back`], [検出帯の後方の長さ [m]], [0.0], [0.0],
    [`path_clearance_left` / `_right`], [検出帯の左 / 右の幅 [m]（経路の中心線から）], [0.45 / 0.45], [0.45 / 0.45],
    [`min_blocking_cells`], [検出帯のセルがこの数以上で停止], [2], [2],
    [`deadband_left_ratio` / `_right_ratio`],
    [不感帯の左 / 右の幅。その側の検出帯の幅に対する割合（0〜1）。
     1.0 の側は停止の判定をしません], [0 / 0], [1.0 / 0],
    [`costmap_margin`], [不感帯の外側で local_costmap に入れない幅 [m]], [0], [0.35],
    [`lookahead` / `lookbehind`], [不感帯と costmap 除外の前方 / 後方の長さ [m]], [0 / 0], [6.0 / 1.0],
    [`avoid`], [1 なら止まっている障害物を迂回する（@subsubsec-obs-avoid）], [0], [0],
    [`avoid_wait`], [この時間以上同じ場所に見え続けたら「止まっている」とみなす [s]], [1.0], [1.0],
  ),
  caption: [検出範囲の項目と既定値（`slow` / `stop` / `wait` は `normal` と同じで、`lookahead` / `lookbehind` だけ 6.0 / 1.0）],
) <tab-obs-zone-default>

#danger[
  #tsuyo[不感帯の中では、経路の上にいる人も無視されます。]
  不感帯を付けるのは、枝葉などで止まってしまう区間だけにしてください。
  左右とも割合を 1.0 にすると、その区間では#tsuyo[障害物があっても止まらずに進みます]（強制通過）。
]

#note[
  左右は#tsuyo[ロボットの進行方向から見た向き]です。
  後方や左右の幅を広げると、横や斜め後ろから追い抜いてくる物が車体の横に並んだ時点で止まります。
  ただし、車体の真横より後ろは見えません（@subsubsec-obs-blind）。
]

=== 地点ごとの個別設定 <subsubsec-obs-override>

属性の設定は、同じ属性のすべての区間に共通です。
特定の区間だけ範囲を変えたいときは、#tsuyo[その区間の始まりの地点に個別設定]を書きます。
個別設定は、経路ファイルの属性に `zone_<項目>` という名前で保存されます（@subsec-way-format）。

#terminal[```json
{
  "type": "normal",
  "value": 0,
  "xy_tolerance": 0.25,
  "yaw_tolerance": 0.25,
  "zone_stop_distance": 3.0,
  "zone_avoid": 1
}
```]

この例では、この地点から次の地点までの区間だけ、検出帯の前方を 3.0 m にし、迂回を有効にします。
個別設定は、@subsec-obs-gui の画面で地点を選んで入力できます。
Map Viewer では、地点の情報に個別設定の件数だけが表示されます。

#warn[
  個別設定を保存すると、#tsuyo[経路ファイル（`waypoints/<名前>.json`）の属性に `zone_<項目>` が書き込まれ、ファイル全体が整形し直されます]。
  Map Viewer で同じ経路を開いたまま保存すると個別設定が消えることがあるなど、注意点は @subsec-way-format の注意書きを参照してください。
]

=== 迂回 <subsubsec-obs-avoid>

`avoid` を 1 にした区間では、#tsuyo[地図にない止まっている障害物]
（置かれた荷物、止まっているロボットや人など）を避けて通ります。
区間ごとに必要なところだけ使う想定のため、#tsuyo[地点ごとの個別設定（`zone_avoid: 1`）で有効にしてください]。

+ 同じ場所に `avoid_wait`（既定 1 秒）以上見え続けた障害物を「止まっている」とみなします。
+ ロボットから 6 m 以内の止まっている障害物を、Nav2 の大域的な障害物地図（global_costmap）に書き込みます。
+ Nav2 が障害物を避けた経路を作り直し、ロボットはその経路で進みます。
  迂回中は状態が `AVOIDING` になります。

#note[
  - 歩いている人は同じ場所に居続けないため迂回の対象にならず、
    これまでどおり止まって待ちます。
    ただし、ゆっくり歩く人（約 0.4 m/s 以下）は止まっているとみなされ、迂回の対象になることがあります。
  - 通れる迂回経路がないときは、Nav2 のリカバリ動作（その場回転や後退）が動くことがあります。
  - 障害物がなくなるか、迂回の区間を抜けると、書き込んだ障害物は消えます。
]

== センサの取り付け位置に合わせる <subsec-obs-mount>

障害物の判定と、自律走行のいくつかのパラメータは、
#tsuyo[RSF がロボットのどこに取り付けられているか]を前提にしています。
同梱の設定は、サンプルのロボット（WizURG）に合わせた値です。
#tsuyo[お使いのロボットで RSF の取り付け位置や車体の大きさが違う場合は、
必ず URDF に RSF を取り込み、そのうえでパラメータを調整してください。]

#plain[
  `obstacle_monitor` は、RSF が見た点を「ロボットの基準点（`base_link`）から見た位置」に直してから、
  床からの高さや、車体と重なっていないかを判断します。
  この直し方の元になるのが URDF に書いた RSF の取り付け位置です。
  ここがずれていると、#tsuyo[床を障害物と見なして止まったり、低い物を見逃したり]します。
]

#danger[
  取り付け位置を URDF に反映しないまま走らせないでください。
  #tsuyo[見えない範囲（死角）の計算や、車体の範囲の判定が実際と食い違い、
  障害物があっても止まらないことがあります。]
]

=== 手順 1：URDF に RSF を取り込む

本システムは、#path[hokuyo_navigation2/urdf/wizurg.xacro] をロボットのモデル（URDF）として使います。
RSF は、このファイルの `yvt` リンクとして書かれています。
`base_link` から RSF までの位置と向きを、`laser_joint3` の `origin` に書き込みます。

#terminal[```xml
<joint name="laser_joint3" type="fixed">
  <parent link="base_link"/>
  <child  link="yvt"/>
  <!-- RSF-X001 frame (YVT window centre) -->
  <origin xyz="0.286 0 0.572" rpy="0 0 0"/>   <!-- ← ここをお使いのロボットの値にする -->
</joint>
```]

#figure(
  stable(
    columns: (auto, 1fr),
    [*値*], [*書く内容*],
    [`xyz`],
    [`base_link` から RSF の基準点（YVT の窓の中心）までの距離 [m]。
     x が前、y が左、z が上です],
    [`rpy`],
    [RSF の傾き [rad]（ロール・ピッチ・ヨー）。
     水平に前向きに取り付けた場合は `0 0 0`],
  ),
  caption: [`laser_joint3` に書く値],
) <tab-obs-mount-urdf>

#warn[
  - リンク名は #tsuyo[`yvt` のまま]にしてください。
    RSF の点群はこの名前の座標系で届き（#path[config/rsf_node_config.yaml] の `lidr_frame`）、
    障害物検出設定画面もこの名前で RSF の位置を読みます。
  - `base_link` は、#tsuyo[Nav2 の `footprint` などの車体の寸法を測る基準点]です。
    RSF の位置もこの点から測ってください。
    サンプルのロボットでは、左右の駆動輪の車軸の中央の真下、床から 0.068 m の高さです。
  - 自分で作った URDF を使う場合も、RSF は `base_link` の子の `yvt` リンクとして入れてください。
    障害物検出設定画面は #path[wizurg.xacro] を読むため、
    #tsuyo[#path[wizurg.xacro] を書き換える方法をおすすめします。]
]

URDF は、モータドライバの起動ファイル #path[launch/icart_mini_drive_launch.xml] の
`robot_state_publisher` が読み込み、`base_link` → `yvt` の TF として配信します。
モータドライバを差し替える場合も、この `robot_state_publisher` は残してください（@subsec-setup-userdriver）。

書き換えたら、ビルドし直します。

#terminal[```bash
cd ~/colcon_ws
colcon build --symlink-install --packages-select hokuyo_navigation2
source install/setup.bash
```]

=== 手順 2：TF を確かめる

#btn[データ取得] でノードを起動し、`base_link` から `yvt` までの TF が URDF に書いた値になっているかを確かめます。

#terminal[```bash
ros2 run tf2_ros tf2_echo base_link yvt
```]

#console(title: "正しく反映されているときの表示（例）")[```
- Translation: [0.286, 0.000, 0.572]
- Rotation: in Quaternion [0.000, 0.000, 0.000, 1.000]
```]

=== 手順 3：パラメータを調整する

取り付け位置と車体の大きさに関係するパラメータを、@tab-obs-mount-params のとおり見直します。
#tsuyo[同じ意味の値が複数のファイルにあるため、すべてそろえてください。]

#figure(
  stable(
    columns: (42%, 1fr),
    [*パラメータ*], [*合わせる内容*],

    table.cell(colspan: 2)[*#path[config/obstacle_monitor.yaml]*],
    [`ground_z`],
    [`base_link` から見た床の高さ [m]（`base_link` が床から 0.068 m 上なら -0.068）],
    [`footprint_min_x` \ `footprint_max_x` \ `footprint_half_width`],
    [車体の後端・前端の x と半幅 [m]（`base_link` 基準）。この範囲の点は自分の車体として捨てます],
    [`min_obstacle_height` \ `max_obstacle_height`],
    [障害物とする床からの高さ [m]。RSF が低い位置にあると遠くの地面が入りやすいため、
     下限を少し上げます],
    [`sensor_min_elevation_deg` \ `sensor_horizontal_fov_deg`],
    [RSF の視野（垂直の下限と水平の幅）。RSF の仕様の値のままで、通常は変えません],

    table.cell(colspan: 2)[*#path[config/nav2/nav2_params.yaml] と #path[nav2_gnss_switch_params.yaml]*],
    [`footprint` \ `footprint_padding`],
    [車体の外形（`base_link` 基準）と余裕。local と global の両方の costmap にあります],

    table.cell(colspan: 2)[*`waypoint_manager`（@tab-pkg-wp-params）*],
    [`initialize_ground_z` \ `initialize_footprint` \ `initialize_footprint_padding`],
    [初期化動作で使う床の高さ・車体の外形・余裕。上の 2 つのファイルと同じ値にします],
    [`initialize_min_obstacle_height` \ `initialize_max_obstacle_height`],
    [初期化動作で障害物とする床からの高さ [m]],
  ),
  caption: [取り付け位置と車体の大きさに関係するパラメータ],
) <tab-obs-mount-params>

#note[
  `waypoint_manager` のパラメータは、走行スクリプトの起動行に `-p <名前>:=<値>` を追加して変更します
  （@subsec-nav-recovery の最後の補足を参照）。
]

=== 手順 4：画面と実物で確かめる

+ 障害物検出設定画面（@subsec-obs-gui）を開き直します。
  RSF の視野（紫の面）と床の検出マップは、URDF の `yvt` の位置と向きから描かれます。
  #tsuyo[視野の頂点が、ロボットのモデル上の RSF の位置にあること]を確かめてください。
+ 「障害物を置いて試す」で、低い箱をロボットに近づけ、
  どの距離から見えなくなるかを確かめます。
+ 実際のロボットで、#tsuyo[経路の上に箱を置き、止まることを確かめます]。
  あわせて、何もない平らな床や坂で止まらないことも確かめます。
  止まってしまう場合は @err-obs-false-stop を参照してください。

== 障害物検出設定画面 <subsec-obs-gui>

検出範囲は、GUI の「障害物検出設定」画面で、
#tsuyo[ロボットの 3D モデルの上に帯を描きながら]設定できます。
設定値は #path[hokuyo_navigation2/config/obstacle_monitor.yaml] に保存されます。

#figure(
  image("img/g_obstacle_normal.png", width: 100%),
  caption: [障害物検出設定画面（`normal` 属性を選んだところ）。
            左が 3D 表示、右が設定パネル],
) <im-obs-gui>

=== 開き方

メイン画面の #btn[障害物検出設定]（紫のボタン）をクリックします。
画面は新しいタブで開きます。
画面を開いただけでは、ロボットは動きません。

#warn[
  この画面は、URDF に書いた RSF の取り付け位置をもとに、視野や見える範囲を描きます。
  #tsuyo[お使いのロボットで RSF の取り付け位置が違う場合は、先に @subsec-obs-mount の手順で
  URDF とパラメータを合わせてから]範囲を設定してください。
]

=== 属性ごとの範囲を変える

+ 右のパネルの「ウェイポイントの属性」で、変更する属性を選びます。
  保存していない変更がある属性には ● が付きます。
+ 3D 表示の帯の辺の真ん中にある ● をドラッグするか、
  右のパネルのスライダー・数値欄で値を変えます。
+ 不感帯は、「不感帯のよく使う設定」の
  #btn[左右とも無視 (強制通過)] #btn[左側だけ無視] #btn[右側だけ無視] #btn[無視しない]
  ですぐに切り替えられます。
+ #btn[保存] を押します。#tsuyo[次に自律走行を始めたときから]新しい値が使われます。

#figure(
  image("img/g_obstacle_pass.png", width: 100%),
  caption: [`pass_through` 属性を選んだところ。
            左側の黄色の帯が不感帯、緑が検出帯、水色が costmap 除外],
) <im-obs-gui-pass>

#tip[
  #btn[保存して走行中にも反映] を押すと、#tsuyo[走行中の `obstacle_monitor` にもその場で反映]されます。
  パネルの上部には、走行中の `obstacle_monitor` があるか、ファイルの値と違うかが表示されます。
  走行を止めずに範囲を調整したいときに使います。
]

=== 地点ごとの個別設定を入力する

+ 「ウェイポイント個別の設定」の「ファイル」で経路ファイルを選びます。
+ 「ウェイポイント」で、範囲を変えたい区間の始まりの地点を選びます。
  3D 表示が、属性の値に個別設定を重ねた範囲に変わります。
+ スライダーや ● で値を変えます。変えた項目はオレンジ色の枠で表示されます。
  #btn[既定に戻す] を押すと、その項目は属性の値に戻ります。
+ #btn[ウェイポイントファイルに保存] を押します。
  経路ファイルの `zone_<項目>` だけが書き換わり、地点の位置や他の属性は変わりません。

#note[
  個別設定の保存先は経路ファイルで、属性の設定の保存先（`obstacle_monitor.yaml`）とは別です。
  走行中に経路ファイルの個別設定を保存すると、`waypoint_manager` が 1 秒ほどで読み直して反映します。
]

=== 見える範囲を確かめる

「YVT で見える範囲」では、センサから見える範囲を 3D 表示に重ねられます。

#figure(
  stable(
    columns: (auto, 1fr),
    [*表示*], [*内容*],
    [YVT の視野], [センサの水平・垂直の視野の境界面（紫）],
    [点群], [障害物として数える空間],
    [床の検出マップ],
    [「物の高さ」で指定した高さの物が、床のどこにあれば検出されるかの色分け。
     緑 = 検出される、橙 = 低すぎて視野の下に隠れる、青 = 水平の視野の外、灰 = 範囲外],
  ),
  caption: [「YVT で見える範囲」の表示],
) <tab-obs-coverage>

「障害物を置いて試す」にチェックを入れると、0.4 m 角の箱を 3D 表示に置けます。
箱をドラッグすると、#tsuyo[選んでいる属性の区間で止まるかどうか]が画面右上に表示されます。
箱の高さは「物の高さ」のスライダーで変えます。
低い箱をロボットの近くに置くと、検出帯の中でも「YVT から見えない」と表示されることを確かめられます。

#note[
  実際の点群では、センサから見えている面のセルしか数えません。
  そのため、実際に検出されるセルは、この画面の数より少なくなります。
]

== 走行中の確認 <subsec-obs-monitor>

自律走行中の RViz2 画面には、「Obstacle Monitor」グループの表示が重なります。

#figure(
  stable(
    columns: (auto, 1fr),
    [*表示*], [*意味*],
    [経路に沿った帯], [検出帯。緑 = 空いている、赤 = 停止中。黄 = 不感帯],
    [橙の柱], [いま見えている障害物のセル],
    [紫の柱], [見えなくなったが覚えている障害物のセル（死角など）],
    [赤の柱], [検出帯の中で検出したセル],
    [薄い黄の柱], [不感帯にあるため無視しているセル],
    [ロボットの上の文字], [`[<属性>] CLEAR` や `[<属性>] WAIT_BLOCKED (N cells)`。
     個別設定がある区間では `[<属性> (+件数)]`],
  ),
  caption: [RViz2 の「Obstacle Monitor」の表示],
) <tab-obs-rviz>

#capture-todo("F-07", [自律走行中の RViz2 画面。経路に沿った検出帯（緑・赤）と
  障害物のセル（橙・赤の柱）が写っているもの], height: 40mm)

端末から確かめる場合は、次のコマンドを使います。

#terminal[```bash
# 判定結果 (CLEAR / WAIT_BLOCKED / AVOIDING / PASS_THROUGH / NO_SENSOR)
ros2 topic echo /obstacle_monitor/status
# いま走っている区間の属性と個別設定
ros2 topic echo /wizurg/obstacle_zone
# 障害物の点が出ているか
ros2 topic hz /obstacle_monitor/obstacle_cloud
```]

== 機能を無効にする <subsec-obs-disable>

検証などで `obstacle_monitor` を使わない場合は、次の Launch ファイルの引数
`use_obstacle_monitor` を `false` にします。

#terminal[```
hokuyo_navigation2/launch/hokuyo_nav2_bringup_launch.xml
```]

#warn[
  無効にすると、Nav2 の障害物地図に障害物が入らなくなります。
  #path[config/nav2/nav2_params.yaml]（GNSS モードでは `nav2_gnss_switch_params.yaml`）の
  `obstacle_layer` のトピックを、`/hokuyo3d/scan` などセンサのトピックに戻してください。
  戻さないと、#tsuyo[障害物があっても止まらず、避けもしません]。
]

== うまくいかないときは <subsec-obs-trouble>

#figure(
  stable(
    columns: (1fr, auto),
    [*症状*], [*参照先*],
    [何もない所で止まって動かない（`WAIT_BLOCKED`）], [@err-obs-false-stop],
    [走行中にいきなり止まる（`NO_SENSOR`）], [@err-obs-nosensor],
    [障害物があるのに止まらない], [@err-obs-not-stop],
    [設定画面で保存できない、走行中に反映されない], [@err-obs-save],
  ),
  caption: [障害物での停止でよくある症状],
) <tab-obs-trouble>

#pagebreak()
