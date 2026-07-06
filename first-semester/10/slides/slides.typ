#import "@preview/touying:0.6.1": *
#import themes.metropolis: *
#import "@preview/curryst:0.5.1": rule, prooftree

#show: metropolis-theme.with(
  aspect-ratio: "16-9",
  config-info(
    title: [Static Annotation Checking#linebreak()（静的アノテーション検査）],
    subtitle: [Concise Guide to Software Verification §10 輪読],
    author: [Reo Hitomi],
    date: datetime(year: 2026, month: 7, day: 16), // TODO: 発表日に合わせる 7/9 and 7/16
    institution: [輪読会],
  ),
)

#set text(font: ("Noto Sans CJK JP"), lang: "ja", size: 18pt)
#show raw.where(block: true): set text(size: 13pt)
#let csize(s, body) = { show raw.where(block: true): set text(size: s); body }

// ---- 層の色分け ----
// 理論（Hoare論理・wp）／C+ACSL／Java+JML を枠の色で宣言する
#let theory-c = rgb("#31597a")
#let acsl-c = rgb("#b83a93") // 本の C/ACSL 枠に合わせた
#let jml-c = rgb("#2f7bb6") // 本の Java/JML 枠に合わせた

#let tagbox(color, tag, body) = block(
  width: 100%,
  stroke: 0.75pt + color,
  radius: 4pt,
  clip: true,
  stack(
    block(
      width: 100%,
      fill: color,
      inset: (x: 0.6em, y: 0.3em),
      text(fill: white, size: 10pt, weight: "bold", tag),
    ),
    block(width: 100%, inset: (x: 0.8em, y: 0.65em), body),
  ),
)
#let theory(body) = tagbox(theory-c, [理論], body)
#let acslbox(body) = tagbox(acsl-c, [C / ACSL], body)
#let jmlbox(body) = tagbox(jml-c, [JAVA / JML], body)
#let corr(body) = tagbox(luma(100), [ACSL / JML との対応], body)

// コードブロックも言語で色を分ける（c = ACSL，java = JML，他は無彩色）
#show raw.where(block: true): it => {
  let spec = if it.lang == "c" { (acsl-c, "C / ACSL") } else if (
    it.lang == "java"
  ) { (jml-c, "JAVA / JML") } else { none }
  let lines = grid(
    columns: (auto, 1fr),
    align: (right, left),
    column-gutter: 0.7em,
    row-gutter: 0.45em,
    ..it
      .lines
      .map(l => (text(fill: luma(150), size: 0.85em, str(l.number)), l))
      .flatten(),
  )
  if spec == none {
    block(
      width: 100%,
      stroke: 0.5pt + luma(180),
      radius: 3pt,
      inset: (x: 0.6em, y: 0.55em),
      it,
    )
  } else {
    block(
      width: 100%,
      stroke: 0.75pt + spec.at(0),
      radius: 4pt,
      clip: true,
      stack(
        block(
          width: 100%,
          fill: spec.at(0),
          inset: (x: 0.6em, y: 0.25em),
          text(fill: white, size: 9pt, weight: "bold", spec.at(1)),
        ),
        block(width: 100%, inset: (x: 0.6em, y: 0.55em), lines),
      ),
    )
  }
}

// ---- 全体地図 ----
// 「言語を広げる → wpに穴が空く → 注釈で埋める」の表．
// 各セクションの頭で現在地をハイライトして再掲する
#let stage-rows = (
  ([代入・順次合成・if], [規則から機械的に計算できる], [契約のみ（`requires` / `ensures`）]),
  ([＋ 関数呼び出し], [契約で近似する → フレーム問題], [`assigns`]),
  ([＋ ループ], [機械的には計算できない], [`loop invariant`（＋ `assert`）]),
  ([＋ 停止性], [部分正当性の外], [`loop variant` / `decreases`]),
)
#let stage-map(current: none) = {
  set text(size: 16pt)
  table(
    columns: (1fr, 1.4fr, 1.3fr),
    stroke: 0.5pt + luma(170),
    inset: 0.55em,
    align: left + horizon,
    table.header(
      table.cell(fill: luma(240))[*扱う言語*],
      table.cell(fill: luma(240))[*wp（最弱事前条件）*],
      table.cell(fill: luma(240))[*穴を埋める注釈*],
    ),
    ..stage-rows
      .enumerate()
      .map(((i, r)) => r.map(c => table.cell(
        fill: if current == i { rgb("#fdecc8") } else { none },
        text(
          fill: if current != none and current != i { luma(130) } else {
            black
          },
          c,
        ),
      )))
      .flatten(),
  )
}

#let pbox(body) = box(
  stroke: 0.75pt + theory-c,
  radius: 4pt,
  inset: (x: 0.55em, y: 0.5em),
  align(center, body),
)

#title-slide()

= はじめに

== 注意

- 本の§10.1〜10.6の順番ではなく，*ホーア論理で扱う言語を少しずつ広げる*順に組み替えています
- 7〜9章のACSL/JML記法（`requires` / `ensures` / `\old` / ghost変数）は既知とします
- 一部例を編集しています

== Background / Goal

*Background*（9章のおさらい）

- 実行時アノテーション検査は，実行したパスしか検査しない
  - 特定の入力でしか起きない違反を見落とし得る
- 状態空間が有限でも，全パスの実行は性能的に非現実的

#v(0.5em)
→ 実行せずに，*すべての入力*について契約の成立を*証明*したい

#v(1em)
*Goal*

注釈付きプログラムに対して，実行なしで契約を証明する

→ これを*静的アノテーション検査(Static Annotation Checking)*という
// 適宜，重要単語については元の英熟語も含めることとする

実装例)
- ACSL: Frama-C の WP プラグイン ／ JML: OpenJML，KeY

== 歴史 (§10.1)

- 1960年代: Floyd が事前・事後条件による非操作的な振る舞い記述を導入
- 1969: Hoare が具体的な推論規則として定式化 → *Hoare論理*
- 1976: Dijkstra が*最弱事前条件*（weakest precondition; wp）の計算を発見
  - 「中間述語の発明」が不要になり，ツール化の基盤に
- 1990年代末: Java向け検証ツール群（Loop, Krakatoa, KeY, Jack, ESC/Java）
  - Javaは言語仕様にsemanticsが明記されていて扱いやすかった
  - 仕様言語はJMLに収斂 → 現在の代表は OpenJML と KeY
- 2009頃: 同じ技術でC向けの Frama-C
  - Cはsemanticsがunderspecifiedなので不可能と思われていたため注目された

== 説明の流れ

本章の説明を，以下の流れで組み替えて説明します

#align(center)[
  *言語機能を増やす → wpの自動計算に穴が空く → 注釈で埋める*
]

#v(0.5em)
#stage-map()

== 凡例: 層を枠の色で分ける

本は理論とACSL/JMLの実例が交互に出てくる

→ スライドでは「今どの層の話か」を枠の色で宣言する

#v(0.5em)
#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 0.8em,
  theory[Hoare論理・wp計算の話],
  acslbox[Cの実例と `ACSL` 注釈], jmlbox[Javaの実例と `JML` 注釈],
)

色は本文と合わせています（Fableありがとう #emoji.hands）

= 最小言語のHoare論理

== いまここ

#stage-map(current: 0)

#v(0.5em)
関数呼び出しもループも無い言語の上で，検証の枠組みを全部組み立てる

== Hoare Triple

Theoretical Backgroundから説明する

#theory[
  Hoare Triple: $ {P} space S space {Q} $
  - $S$: 文，$P$: 事前条件，$Q$: 事後条件
  - 意味: $P$ を満たす状態で $S$ を実行し，*終了したならば*，終了状態で $Q$ が成り立つ
]

- 「終了したならば」→ これは*部分正当性 (partial correctness)*．停止性は問わない（→ §停止性）
- コードを実行せずに，*すべての入力状態*について一度に主張している

#v(0.5em)
#corr[`requires` = $P$，`ensures` = $Q$．契約はHoare Tripleの冗長な書き方（本文の言）]

== 対象の言語を決める

本は対象言語を明記せずに進む（CでもJavaでもない「概念としてのプログラム」）

→ ここでは*文法を固定*する．§10.2の規則が扱うのは実質これだけ：

#theory[
  文$S$: $ S ::= x := E quad | quad S ; S quad | quad "if" c "then" S "else" S $
  - $E$, $c$: 副作用のない式（算術・比較）
  - 状態 = 変数から値への写像
  - $P$, $Q$ = 算術を含む*一階述語論理*の式
    - プログラム変数 $x$ は「現在の状態での $x$ の値」を指す項として現れる
]

- 関数呼び出し・ループはまだ*無い*
- Cとの差分（副作用・`return` など）は最後に回収する

#text(size: 14pt)[補足: これは定番の教科書言語（いわゆるwhile言語．whileは後で足す）の核．この上のHoare論理は*健全*かつ*相対完全*（真なTripleには必ず証明がある; Cook 1978）と知られていて，文法を固定して進めて問題ない]

== 証明規則: 大きな文を小さく割る

#theory[
  順次合成
  $ frac({P} S_1 {R} quad {R} S_2 {Q}, {P} S_1 \; S_2 {Q}) $
]

- 読み方: 線の上の2つが示せれば，下が言える
- $R$ は*中間述語 (intermediate predicate)*と呼ばれ，「発明 (invent)」する必要がある ← 自動化の障害

#v(0.5em)
#theory[
  if-then-else
  $ frac({P and c} S_1 {Q} quad {P and not c} S_2 {Q}, {P} "if" c "then" S_1 "else" S_2 {Q}) $
]

== 代入の公理

#theory[
  $ {Q[x := E]} space x := E space {Q} $
  - $Q[x := E]$: $Q$ の中の $x$ を $E$ で置換した式
]

- 例: $x := y + 2$ の後で $x > 0$ が欲しい → 事前に $y + 2 > 0$ が必要
- *向きに注意*: 事後条件から事前条件へ，逆向きに置換が走る

#v(0.5em)
#theory[
  関数まるごとの規則
  $ frac({P} "body" {Q}, {P} "void m() {body}" {Q}) $
  - 契約 $(P, Q)$ の検証は，本体の検証に帰着する
  - 文法にも関数*定義* `void m() {S}` をここで足す（関数*呼び出し*は§関数呼び出しで足す）
]

== Example 10.1: swap

#grid(
  columns: (1fr, 1.2fr),
  gutter: 1em,
)[
  ```c
  //@ ensures x == \old(y) &&
  //          y == \old(x);
  void swap () {
      int t = x;
      x = y;
      y = t;
  }
  ```
  #text(size: 11pt)[Huisman & Wijs (2023), Fig. 10.2, p. 223]
][
  古典的なHoare論理で書くと：
  #theory[
    $ {x = A and y = B} "swap()" {x = B and y = A} $
    - $A$, $B$: *論理変数 (logical variable)*．あり得るすべての値について暗黙に成り立つ
  ]
  典型的な用途は「元の値の保持」

  → `\old` は論理変数の糖衣
]

== Example 10.2: swapの証明

規則を*下から上に*当てて，代入の公理に帰着するまで分解する：

#theory[
  #set text(size: 9pt)
  #align(center, prooftree(
    rule(
      ${x = A and y = B} #raw("swap()") {x = B and y = A}$,
      ${x = A and y = B} #raw("int t = x") {x = A and y = B and t = A}$,
      rule(
        ${x = A and y = B and t = A} #raw("x = y; y = t") {x = B and y = A}$,
        ${x = A and y = B and t = A} #raw("x = y") {x = B and y = B and t = A}$,
        ${x = B and y = B and t = A} #raw("y = t") {x = B and y = A}$,
      ),
    ),
  ))
]

- 一番下が示したいこと．葉がすべて代入の公理のインスタンスになったら証明完了
- 途中に挟まる述語が中間述語．`int t = x` は文法上は代入 $t := x$ の扱い（型・宣言は無視）
- 厳密には弱化・強化の規則も要る（本の脚注．本書の範囲外）

== 中間述語は「計算」できる (Dijkstra 1976)

中間述語は発明しなくていい．事後条件から*逆算*できる

#theory[
  $op("wp")(S, Q)$ = ${op("wp")(S, Q)} S {Q}$ が正しいTripleになる*最弱*の述語

  $
    op("wp")(S_1 ; S_2, Q) & = op("wp")(S_1, op("wp")(S_2, Q)) \
       op("wp")(x := E, Q) & = Q[x := E] \
    op("wp")("if" c "then" S_1 "else" S_2, Q) & = (c => op("wp")(S_1, Q)) and (not c => op("wp")(S_2, Q))
  $
]

関数の検証は $P => op("wp")("body", Q)$ を示すことに帰着する

== wpでswapを機械的にやり直す

$Q = (x = B and y = A)$ から後ろ向きに計算するだけ：

#theory[
  $
    op("wp")(#raw("y = t"), space x = B and y = A) & = (x = B and t = A) \
    op("wp")(#raw("x = y"), space x = B and t = A) & = (y = B and t = A) \
    op("wp")(#raw("t = x"), space y = B and t = A) & = (y = B and x = A)
  $
  #text(size: 13pt)[（コードの `int t = x` は，文法上の代入 $t := x$ として計算．型は無視）]
]

- Example 10.2 で発明した中間述語が，置換だけで出てきた
- $P = (x = A and y = B)$ は $op("wp")("body", Q)$ と一致 → $P => op("wp")$ は自明に成立
  - 一般には一致まではせず，含意$P => op("wp")("body", Q)$ を示す必要がある

== 検証器の設計

#align(center)[
  #grid(
    columns: 7,
    align: horizon,
    gutter: 0.5em,
    pbox[注釈付き#linebreak()コード],
    $arrow.r$,
    pbox[wp計算#linebreak()#text(size: 13pt)[検証条件の生成]],
    $arrow.r$,
    pbox[SMTソルバ#linebreak()#text(size: 13pt)[Alt-Ergo / Z3 / CVC5]],
    $arrow.r$,
    pbox[OK ／ 反例#linebreak()／ *わからない*],
  )
]

#v(0.5em)
- $P$ も $op("wp")("body", Q)$ も一階述語論理の式 → 自動定理証明器に投げられる
- ただし算術入り一階論理は決定不能．「わからない」があり得る
  → 人間が証明を助ける仕組みが要る（→ §ループの `assert`）
- 実言語には副作用・`return` 等がある → 一時変数への分解や出口ごとの事後条件で対応（各ツールがうまいことやっている）

#v(0.5em)
#corr[この形の実装が WP（Frama-C）/ OpenJML / KeY]

= ＋関数呼び出し

== いまここ

#stage-map(current: 1)

#v(0.5em)
関数呼び出しを足す．呼び出し先は*契約で近似*する——が，それだけでは穴がある

== 検証はmodular

#theory[
  文法の拡張: $ S ::= dots quad | quad m() $ （関数呼び出し文．引数付き $m(x)$ も同様）
]

- 関数ごとに*独立*に検証する．呼び出しはインライン展開しない（再帰・実装のないライブラリ関数でも破綻しない）
- 呼び出し先については，実装ではなく*契約だけ*を使う

#theory[
  $ frac(P => "Pre"_m (x) quad P and "Post"_m (x) => Q, {P} space m(x) space {Q}) $
  - $"Pre"_m (x)$, $"Post"_m (x)$: $m$ の事前・事後条件に実引数 $x$ を代入したもの
  - 証明義務は2つ: 呼ぶ時点で $m$ の事前条件が成り立つ／$m$ の事後条件から $Q$ が出る
]

== Example 10.3: activityBonus

#grid(
  columns: (1fr, 1fr),
  gutter: 1em,
)[
  #csize(11.5pt)[
    ```c
    /*@ requires c >= 0;
        ensures s->credits ==
          \old(s->credits) + c;
    */
    void addCredits(Student *s, int c) {
        s->credits = s->credits + c;
    }
    ```
  ]
  #text(size: 11pt)[7章の Fig. 7.3, p. 163]
][
  #csize(11.5pt)[
    ```c
    /*@ requires 0<=bonus<=5 &&
                 s->active == true;
        behavior Bachelor: ...（略）
    */
    void activityBonus(Student *s,
                       int bonus) {
        if (active(s)) {
            addCredits(s, bonus);
        }
    }
    ```
  ]
  #text(size: 11pt)[9章の Fig. 9.3, p. 212]
]

- `activityBonus` の検証で `addCredits` の*本体は見ない*．`ensures` だけから事後条件を導く

== Example 10.3: 検証のステップ

`s->status == bachelor` で，加算後も180を超えないケースの検証（本文の例）：

#theory[
  #set text(size: 15pt)
  + 仮定できるもの＝ `activityBonus` の requires とケースの仮定：
    `0 <= bonus <= 5`，`s->active == true`，`s->status == bachelor`，`\old(s->credits) + bonus <= 180`
  + 呼ぶ*前*の義務＝ `addCredits` の requires の確認：
    `c >= 0` ⟸ `0 <= bonus` ✓
  + 呼んだ*後*に使えるのは `addCredits` の ensures だけ：
    `s->credits == \old(s->credits) + bonus`
  + 1と3から，`behavior Bachelor` の ensures（180以下なら加算値）が出る ✓
]

- 前頁の関数呼び出し規則を1回当てたのと同じこと．どの行も*契約の式*しか使っていない

== ところが，これでは足りない例 (Example 10.4)

`Point(int x, int y)` と `Line(Point begin, Point end)` のクラスを考える

#grid(
  columns: (1fr, 1.15fr),
  gutter: 1em,
)[
  #csize(11.5pt)[
    ```java
    // Point（抜粋）
    /*@ requires dx >= 0;
        ensures x == \old(x) + dx;
    */
    void moveHorizontal(int dx) {
        x = x + dx;
    }
    ```
  ]
  #text(size: 11pt)[Fig. 10.3, p. 226]
][
  #csize(11.5pt)[
    ```java
    // Line（抜粋）
    //@ ensures \result ==
    //    (begin.getY() == end.getY());
    /*@ pure */ boolean isHorizontal();

    /*@ requires dx >= 0 && isHorizontal();
        ensures isHorizontal();
    */
    void stretchLine (int dx) {
        end.moveHorizontal(dx);
    }
    ```
  ]
  #text(size: 11pt)[Fig. 10.4, p. 227]
]

- `stretchLine`を`dx >= 0` かつ `isHorizontal()` のときに呼ぶと，呼び出し後も `isHorizontal()` が成り立つことを示したい
- `moveHorizontal` の契約は `y` について*何も言っていない*
- → 呼び出し後，`y` について何も仮定できない → `isHorizontal()` を導出できない

== Frame Problem

- modular検証には，契約(`requires`, `ensures`)に加えて次の情報が要る：
  - *フレーム*: 関数が変更しうる場所
  - *アンチフレーム*: 変更しない場所
- `ensures` だけからは「何が変わらないか」が出てこない．これが*フレーム問題 (frame problem)*
  - 名前はAI由来（McCarthy & Hayes 1969）．「変化しないものをいちいち全部書きたくない」問題の検証版

#v(0.5em)
`ensures y == \old(y)` と書き足せばよいのでは？

- 変わらない変数の方が圧倒的に多い．変数を1つ足すたびに全関数の契約を直すことになる
- 書き漏れも起きる → 冗長でエラーの元（本文）

== 解決: assigns (Example 10.5)

*変更しうる場所のリスト*の方を契約に書く：

```java
/*@ requires dx >= 0;
    assignable x;              // ← これを足す
    ensures x == \old(x) + dx;
*/
void moveHorizontal(int dx) { x = x + dx; }
```

- 過大近似でよい（実際に変更する場所を含んでいればよい）
- 書かなければ「どこでも変更しうる」という扱い（安全側の既定）
- `\nothing`（副作用なし）や `a[i..j]` のような場所集合も書ける

#v(0.5em)
#corr[ACSL: `assigns` ／ JML: `assignable`（`modifiable`, `modifies` も同義）]

== wp規則（呼び出し）

関数呼び出しを含む`body`のwpの計算規則を，Assignable句を使って書く

#theory[
  $ op("wp")(m(), Q) = "Pre"_m and (forall v in A_m . "Post"_m => Q) $
  - $A_m$: `assigns` に載っている場所の集合
]

読み方（$forall v in A_m$ は「$m$によって変わりうる変数がどれも任意の値をとりうる」の意）：

- $A_m$ の各変数は，呼び出し後「$"Post"_m$ を満たす*任意の値*」になったとみなす
  - `assigns` に載る = 事後条件に書かれた以上のことは何もわからない
- $A_m$ に*載っていない*変数は，呼び出し前の情報をそのまま使ってよい

→ これが `assigns` の効き目

= ＋ループ

== いまここ

#stage-map(current: 2)

#v(0.5em)
ループを足す

ここで初めて「wpが計算できない」事態になり，人間の（頭を使う）お仕事が生まれる

== whileの規則

#theory[
  文法の拡張: $ S ::= dots quad | quad "while" c "do" S $
]

#theory[
  $ frac({c and I} S {I}, {I} "while" c "do" S {not c and I}) $
  - $I$: *ループ不変条件 (loop invariant)*．どの周回でも保存される述語
  - ループ後には $not c and I$ が使える
]

- 「$c$ が成り立ってもう一周するなら，本体の前後で $I$ が保たれる」を示す
- $I$ は一般に自動では見つからない → wpのようには計算できない → *人間が注釈で与える*
- この形で足りるのか？ → 部分正当性の範囲では足りる：真なTripleにはそれを導ける $I$ が必ず*存在する*（相対完全性）．難しいのは存在ではなく*発見*

== loop invariant の証明義務

$I$ を与えたら，示すべきことは3つ：

+ ループ開始時に $I$ が成り立つ
  - ループ前のコードを $S_1$ として $P => op("wp")(S_1, I)$
+ 本体が $I$ を保存する
  - $c and I => op("wp")(S, I)$
+ 終了時，$not c and I$ から後続コードのwpと事後条件が出る
  - ループ後のコードを $S_2$ として $not c and I => op("wp")(S_2, Q)$

== Example 10.6: search

#grid(
  columns: (1.25fr, 1fr),
  gutter: 1em,
)[
  #csize(10.5pt)[
    ```c
    /*@ requires \valid(a + (0..(length-1)));
        requires a != \null && 0 < length;
        ensures \result == true ==>
          \exists integer i;
            0 <= i < length && a[i] == val;
    */
    bool search(int* a, int val, int length) {
      bool found = false;
      int i = 0;
      /*@
      loop invariant found ==>
        (\exists integer j;
           0 <= j < i && a[j] == val);
      loop invariant 0 <= i <= length;
      loop assigns found, i;
      */
      while (i < length && !found) {
        if (a[i] == val) { found = true; }
        i++;
      }
      return found;
    }
    ```
  ]
  #text(size: 11pt)[Fig. 10.6/10.7, p. 231 より]
][
  定番パターン
  - *「ここまで見た要素はすべて〜」*型の不変条件
  - ループ変数の範囲 `0 <= i <= length` はほぼ常に必要（それだけでは足りない）

  #v(0.5em)
  - 終了時 $not c and I$ から `ensures` が出る
  - `loop assigns`: ループが触る変数．それ以外は不変扱い（ループ版のフレーム）
]

== Example 10.6: thirdPower

#grid(
  columns: (1.15fr, 1fr),
  gutter: 1em,
)[
  #csize(11pt)[
    ```c
    /*@ requires n >= 0;
        assigns \nothing;
        ensures \result == n * n * n;
    */
    int thirdPower(int n) {
      int u = 0; int v = 1;
      int w = 6; int k = 0;
      /*@
      loop invariant 0 <= k <= n;
      loop invariant u == k * k * k;
      loop invariant v == 3*k*k + 3*k + 1;
      loop invariant w == 6 * (k + 1);
      loop assigns k, u, v, w;
      */
      while (k < n) {
        u = u + v;
        v = v + w;
        w = w + 6;
        k = k + 1;
      }
      return u;
    }
    ```
  ]
  #text(size: 11pt)[Fig. 10.5/10.7, pp. 230–231 より]
][
  何をやっているか: べき乗関数なしで，*加算だけ*で $n^3$ を計算（差分法）
  - $(k+1)^3 - k^3 = 3k^2 + 3k + 1$（← `v`）
  - `v` の階差が $6k + 6$（← `w`）

  #v(0.5em)
  不変条件は「各周回での各変数の値」をそのまま書き下したもの

  #v(0.5em)
  もっと複雑なループの $I$ は人間にも難しい
  → 自動推論は現役の研究テーマ（→ Further Reading）
]

== 補足: assert

`assert P;` を任意の地点に置ける：

- その地点で $P$ を*示す義務*が生まれる
- 以降のコードでは $P$ を*仮定*してよい

→ 複雑な計算（非線形算術など）でSMTソルバが迷子になるときの誘導

- 文献の例: Java Card の `Decimal`（固定小数点演算）の検証

#v(0.5em)
```c
int x = a*a + 2*a*b + b*b;
//@ assert x == (a+b)*(a+b);  // 式変形を明示的に与える
```

（例は本にはないので作った）

== Example 10.7: ghost変数とループ

例としては地味だが，実務のハマりどころを2つ含む：

#csize(11.5pt)[
  ```c
  /*@ ghost int countThings; */

  /*@ assigns countThings;
      ensures countThings == (\old(countThings) + 1);  */
  struct thing* thingInit() {
    //@ ghost countThings = countThings + 1;
    return malloc(sizeof(struct thing));
  }

  /*@ loop invariant countThings == (\at(countThings, Pre) + i);  ... */
  for (int i = 0; i < p; i++) { storage[i] = thingInit(); }
  ```
]
#text(size: 11pt)[Fig. 10.8, p. 233 より抜粋]

- 「ループ開始前の値」の指し方が言語で違う：
  - JML: ループ不変条件内の `\old(E)` はループ開始前を指す
  - ACSL: `\at(E, Pre)`（関数開始時）などラベルで明示する
- 完全に検証するには「`malloc` が `countThings` を変えない」注釈も要る
  → フレーム問題は外部関数にも及ぶ

= ＋停止性

== いまここ

#stage-map(current: 3)

#v(0.5em)
「終わった*ならば*正しい」から「*必ず終わって*正しい」へ

== 停止性はLiveness

- 停止しない反例は*無限実行* → 実行時検査では原理的に検出できない
- 静的なら証明できる：*完全正当性 (total correctness)* $[P] space S space [Q]$（完全正当性版のHoare Triple）
  - さっきまでのHoare Triple: ${P} space S space {Q}$ は部分正当性のみ
  - ほとんどの規則は部分正当性と同じ．違うのは*ループだけ*

#v(0.5em)
#theory[
  $ frac([c and I and V = v] space S space [I and V < v], [I] "while" c "do" S [not c and I]) $
  - $V$: *variant式*．well-founded（無限には減少できない）なもの
  - 毎周，厳密に減少することを示す（$v$ は元の値を覚える論理変数）
]

== variant式 (Example 10.8)

- 減り続けて下限があるなら，ループは有限回で終わる
- variantも一般には自動で見つからない（提案してくれるツールはある）
  → 不変条件と同じく，*人間が注釈で与える*

#v(0.5em)
```c
/*@ ...
    loop variant n - k;      // thirdPower: 毎周 k が増える
*/
```
```c
/*@ ...
    loop variant length - i; // search: 毎周 i が増える
*/
```

#v(0.5em)
#corr[ACSL: `loop variant` ／ JML: `decreases`]

= 試してみた（Frama-C / WP）

== セットアップ

- Frama-C 32.1 + Alt-Ergo（Docker イメージ `framac/frama-c:32.1`）
  - 再現は `10/wp-demo.sh`（要Docker）．「落ちる版」の生成込みで一括実行できる
- 検証は `frama-c -wp <file.c>`
  - wpを計算して検証条件（goal）を作り，ソルバに投げる，あの図の通りの動き

#v(0.5em)
試すこと：

+ `swap` — そのまま通る
+ `thirdPower` / `search` — 通る．そして `loop invariant` を消すと落ちる
+ フレーム問題の再現 — `assigns` を消すと呼び出し側が落ちる

== swap: そのまま通る

#grid(
  columns: (1fr, 1.3fr),
  gutter: 1em,
)[
  #csize(12pt)[
    ```c
    int x, y;

    /*@ assigns x, y;
        ensures x == \old(y) &&
                y == \old(x);
    */
    void swap() {
      int t = x;
      x = y;
      y = t;
    }
    ```
  ]
][
  #csize(11pt)[
    ```console
    $ frama-c -wp example-wp-swap.c
    [kernel] Parsing example-wp-swap.c
    [wp] 2 goals scheduled
    [wp] Proved goals:    4 / 4
      Terminating:     1
      Unreachable:     1
      Qed:             2
    ```
  ]

  - `Qed`: ソルバに投げるまでもなく，wp計算器の単純化だけで証明が閉じたの意
]

== ループ: loop invariant を消すと落ちる

#grid(
  columns: (1fr, 1.2fr),
  gutter: 1em,
)[
  #csize(11pt)[
    ```console
    $ frama-c -wp example-wp-thirdpower.c
    [wp] 13 goals scheduled
    [wp] Proved goals:   15 / 15
      Qed:              11
      Alt-Ergo 2.5.4:    2
    ```
  ]
  `search` も同様に 11 / 11 で全部通る
][
  #csize(11pt)[
    ```console
    $ # loop invariant u == k*k*k を消す
    $ frama-c -wp thirdpower-noinv.c
    [wp] 11 goals scheduled
    [wp] [Timeout] typed_thirdPower_ensures
    [wp] Proved goals:   12 / 13
      Timeout:           1
    ```
  ]
]

#v(0.5em)
- 静的検査はループを不変条件で抽象化する．不変条件が弱いと，*正しいコードでも*証明が通らない
- 落ち方は反例ではなく Timeout（＝証明できなかった）．バグ検出とは違う失敗の仕方

== フレーム問題: assigns を消すと落ちる

#grid(
  columns: (1.1fr, 1.2fr),
  gutter: 1em,
)[
  #csize(10.5pt)[
    ```c
    int bx, by; /* begin */
    int ex, ey; /* end   */

    /*@ requires dx >= 0;
        assigns ex;   // ← これを消す
        ensures ex == \old(ex) + dx;
    */
    void moveHorizontal(int dx) {
      ex = ex + dx;
    }

    /*@ requires dx >= 0 && by == ey;
        assigns ex;
        ensures by == ey;
    */
    void stretchLine(int dx) {
      moveHorizontal(dx);
    }
    ```
  ]
  #text(size: 11pt)[Fig. 10.3/10.4 のC移植]
][
  #csize(10.5pt)[
    ```console
    $ frama-c -wp example-wp-frame.c
    [wp] Proved goals:   10 / 10

    $ # assigns ex; を消すと
    [wp] [Timeout] typed_stretchLine_ensures
    [wp] Proved goals:    7 / 9
    [wp:pedantic-assigns] Warning:
      No 'assigns' specification for
      function 'moveHorizontal'.
      Callers assumptions might be
      imprecise.
    ```
  ]

  - 実装は `ey` に*触ってすらいない*のに，呼び出し側の検証が落ちる（`assigns` 無し = どこでも変更しうる扱い）
]

= まとめ

== まとめ

#stage-map()

#v(0.4em)
- 検証は $P => op("wp")("body", Q)$ に帰着し，SMTソルバで自動証明する
- wpの穴（フレーム・ループ・停止性）は人間が注釈で埋める．注釈は仕様の一部でもある

== Further Reading

- 本章はsequentialなプログラムのみ
  - マルチスレッドには並行分離論理（Hoare論理の拡張）
  - ツール: VerCors, VeriFast, Viper
- ループ不変条件の自動推論は現役の研究テーマ
  - 古典: 抽象解釈，Daikon（動的候補生成），Houdini
  - 最近はLLMで候補を生成してSMTで検査するハイブリッドが活発
    （候補生成は不健全でよく，正しさは検査器が保証する，という分業）

== 参考文献

#text(size: 14pt)[
  - Huisman, M., Wijs, A. (2023). _Concise Guide to Software Verification: From Model Checking to Annotation Checking_. Texts in Computer Science. Springer Cham. ISBN 978-3-031-30167-4.（§10）
  - Hoare, C.A.R. (1969). An axiomatic basis for computer programming. _Commun. ACM_ 12(10):576–580.
  - Dijkstra, E.W. (1976). _A Discipline of Programming_. Prentice Hall.
  - Frama-C / WP: https://www.frama-c.com/wp.html（実験は Frama-C 32.1 を使用）
  - OpenJML: https://www.openjml.org/
]
