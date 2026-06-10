#import "@preview/touying:0.6.1": *
#import themes.metropolis: *

#show: metropolis-theme.with(
  aspect-ratio: "16-9",
  config-info(
    title: [Bounded Model Checking と Bounded Symbolic Execution],
    subtitle: [Concise Guide to Software Verification §6.3–6.4 輪読],
    author: [Reo Hitomi],
    date: datetime(year: 2026, month: 6, day: 11),
    institution: [輪読会],
  ),
)

#set text(font: ("Noto Sans CJK JP"), lang: "ja", size: 18pt)
#show raw.where(block: true): set text(size: 13pt)
#let csize(s, body) = { show raw.where(block: true): set text(size: s); body }

// Frame all code blocks with a thin light border; add line numbers to C code
#show raw.where(block: true): it => {
  let frame = block.with(
    width: 100%,
    stroke: 0.5pt + luma(200),
    radius: 3pt,
    inset: (x: 0.6em, y: 0.55em),
  )
  if it.lang == "c" {
    frame(grid(
      columns: (auto, 1fr),
      align: (right, left),
      column-gutter: 0.7em,
      row-gutter: 0.45em,
      ..it.lines
        .map(l => (text(fill: luma(150), size: 0.85em, str(l.number)), l))
        .flatten(),
    ))
  } else {
    frame(it)
  }
}

#let ksat = $tack.r.double$
#let knsat = $tack.r.double.not$

#title-slide()

= Bounded Model Checking #linebreak()（有界モデル検査）

== 注意

- 一部内容を前後しています
- 一部例を編集しています

== Background / Goal

*Background*

- ランタイム検証はソフトウェアの正しさを保証するものではない
  - 特定の実行においてのみ起こるバグを見落とし得る
- かといって完全な保証には完全な状態空間の探索が必要で，現実的ではない

#v(0.5em)
→ 現実的な範囲で，*正しさを保証できる*手法が欲しい

#v(1em)
*Goal*

ソフトウェア(ソースコード)に対して，*状態を制限することで*必要な範囲で*正しさを保証する*

→ これを *Bounded Model Checking（有界モデル検査）* という

== Idea

アイデア：

#h(2em) 現実的に網羅可能な程度に状態を制限し，制限されたプログラムにて正しさを検証する
#v(1.5em)

（まず数学的に議論するために，クリプキ構造に対して考える）

+ クリプキ構造 $K$ に対して，LTL式 $phi$ を，長さ $k$ のパスで検証する
+ 以下の条件を満たすまで，$k$ を大きくして再試行
  + *反例が出た*：$phi$ が保証されないパスがわかった
  + *$k$ が十分大きくなった*：必要な保証（十分な $k$ の元で $K ksat phi$）を得た
    - 何をもって十分大きいとする？ 
    #h(1em) → クリプキ構造だとわかりにくいが，CBMC だと判断指標がある

#v(0.5em)
有限パス長 $k$ での検査は，*SATに帰着*する（後述）

== 補足: SATとは？

*充足可能性問題（SATisfiability）*

原子命題集合 ${p_i}$ からなる論理式 $psi$ が真になるような ${p_i}$ への真偽値の割り当てが存在するか？

#v(0.5em)
- NP完全で多項式時間で解けない（と予想されている）（cf. $P eq.not "NP"$ 問題）
- が，実用上はそこそこ大きい問題に対しても動作するソルバーがある
  - e.g. MiniSat など

== 注: SafetyとLiveness

*本章ではSafetyのみを扱う*

理由：
+ 具体的なツールCBMCがSafetyチェックしか提供していないから
+ Livenessの保証が難しいから（不可能ではない）
  - Safetyは反例が*有限*だから，有限の範囲で反例が無いことを示せばよい
  - Livenessは反例が*無限*だから，反例の不存在を示しにくい

#v(0.5em)
BMC一般ではLivenessも検証できるらしい．

#text(size: 13pt)[
  参考: Clarke EM, Biere A, Raimi R, Zhu Y (2001) Bounded model checking using satisfiability solving. Formal Methods Syst Design 17:7–34
]

== クリプキ構造 $K$ への検証をSATに帰着する (1/3)

*目標*: $K$ に対するSafety $phi$ の検証を有限長 $k$ のパスにおいて検証する

- $K$: クリプキ構造，$k$: パスの長さ，$phi = upright(G) p$: Safetyを表すLTL式（$p$ はAtomic）

#v(0.5em)
SATベースのBMCは，$phi$ が長さ $k$ の $K$ のパスに沿って無効（$K knsat phi$）な時のみ*充足可能*な論理式 $[[K, phi]]_k$ を生成する

- $[[K, phi]]_k$ が充足不能なら，*長さ $k$ 以下において* $K ksat phi$ を得る
- 十分な $k$ に対して言えれば，実質 $K ksat phi$ とみなす

== クリプキ構造 $K$ への検証をSATに帰着する (2/3)

$phi$ が長さ $k$ の $K$ のパスに沿って無効である

$arrow.l.r.double$ (${s_i} = s_0, s_1, dots, s_k$ が有効なパス) $and$ ($s_i$ のいずれかで $not p$ が成り立つ)

#text(size: 14pt)[（${s_i}$ の要素数は $k+1$ だが，長さ $k$ と呼ぶ）]

#v(0.5em)
前半（有効なパス）:
$ [[K]]_k = I(s_0) and and.big_(i=0)^(k-1) T_(arrow.r)(s_i, s_(i+1)) $

- $I(s_0)$: $s_0$ が $K$ の初期状態なら真
- $T_(arrow.r)(s_i, s_(i+1))$: 遷移 $(s_i, s_(i+1))$ があるなら真

== クリプキ構造 $K$ への検証をSATに帰着する (3/3)

後半（$not p$ な状態を含む）:
$ [[phi]]_k = or.big_(i=0)^(k) C_(not p)(s_i) $

- $C_(not p)(s_i)$: 状態 $s_i$ にて $p$ が成り立たないなら真
- #text(size: 14pt)[Note: 本文では $or.big_(i=0)^(k-1)$ だが，誤植と思われる（Example 6.2 と不整合）]

#v(0.5em)
2つを合わせて
$ [[K, phi]]_k = [[K]]_k and [[phi]]_k $
とすれば，*有限の論理式*を得られた

→ あとはSATソルバーに入れて充足可能性を確認すればよい

== Example 6.2: 2bitカウンター (1/2)

2bitカウンターで，SATへの帰着を試す#footnote[Huisman & Wijs (2023), Example 6.2, pp. 122–123]

- カウンターを $"count" = b a_((2))$ と表し，$s.a, s.b$ と参照する
- 遷移 $s arrow.r s'$ が有効 $arrow.l.r.double (s'.a arrow.l.r.double not s.a) and (s'.b arrow.l.r.double s.a xor s.b)$

#v(0.5em)
*検証したいこと*: 初期状態 $b a = 00$ から，$b a = 11$ に長さ2（${s_0, s_1, s_2}$）で到達可能か

#h(7em)（「$b a = 11$ に到達しない」というSafety $upright(G) not (b a = 11)$）
#v(0.5em)

- $I(s_0) = not a_0 and not b_0$
- $T_(arrow.r)(s_i, s_(i+1)) = (a_(i+1) arrow.l.r.double not a_i) and (b_(i+1) arrow.l.r.double (a_i xor b_i))$
- $C_(not p)(s_i) = a_i and b_i$

== Example 6.2: 2bitカウンター (2/2)

#text(size: 16pt)[
$ [[K, phi]]_2 = quad & underbrace(not a_0 and not b_0, I(s_0)) \
  and & underbrace((a_1 arrow.l.r.double not a_0) and (b_1 arrow.l.r.double (a_0 xor b_0)), T_(arrow.r)(s_0, s_1)) \
  and & underbrace((a_2 arrow.l.r.double not a_1) and (b_2 arrow.l.r.double (a_1 xor b_1)), T_(arrow.r)(s_1, s_2)) \
  and & underbrace((a_0 and b_0) or (a_1 and b_1) or (a_2 and b_2), [[phi]]_2) $
]

#v(0.5em)
- SATソルバーで検証 → *充足するものがない* → 長さ2では到達不可能
- $k = 3$ では充足するものがある（$00 arrow.r 01 arrow.r 10 arrow.r 11$）

= CBMC

== CBMC とは

先の例は，BMCの考え方と仕組みを*クリプキ構造*に対して説明したもの

→ Cプログラムに対するBMCツールとして*CBMC*がある

#v(0.5em)
*注意*

- CBMCはCプログラムから直接SAT論理式を作る
  - クリプキ構造を経由しない（先の例は考え方であって，CBMCのアルゴリズムそのものではない）
  - 具体的にどう変換するかは（本書では）説明されていない

#v(0.5em)
*Goal*: Cプログラムを状態の制限された有限の実行で終わるプログラムに変換し，SATに帰着してSafetyを検証する

- 説明すること: 有限化の方法 / Safety検証の組み込み方
- 説明しないこと: SATへの帰着方法

== 有限化のアイデア: ループ展開 (1/2)

クリプキ構造の例では*実行パスの長さ $k$* で制限をかけていたが，Cプログラムではパスの長さは自明ではない

- 何をもって1単位の実行なのか自明でない
- どこまで網羅的に検証されたかも自明でない

#grid(columns: (1fr, 1fr), gutter: 1em)[
```c
int n = 22;
int cnt = 0;

while (n > 1) {
  if (n % 2 != 0) n -= 1;
  cnt += 1;
  n /= 2;
}
```
][
「実行パスの長さが10以下」とは，どんな場合か？

#v(0.5em)
→ ループを*定数回に制限して展開*したプログラムなら，直感的に分析しやすい
]

== 有限化のアイデア: ループ展開 (2/2)

#grid(columns: (1.3fr, 1fr), gutter: 1em)[
#csize(11pt)[
```c
int n = 22;
int cnt = 0;

if (n > 1) { // iter 1
  if (n % 2 != 0) n -= 1;
  cnt += 1;
  n /= 2;

  if (n > 1) { // iter 2
    if (n % 2 != 0) n -= 1;
    cnt += 1;
    n /= 2;
  
    if (n > 1) { // iter 3
      // Body
  
      if (n > 1) { // iter 4
        // Body
      }
    }
  }
}
```
]
][
ループが*高々4回*に制限されたコード

→ 「4ループ以下のすべての場合」を検証していると直感的にわかる

#v(0.5em)
CBMCでは，この*ループ展開回数*を $k$ とする

- $k$ は自動導出 or 手動設定
- 手動設定時，標準では全ループ同一の $k$（個別調整も可能）
]

== $k$ が十分であることをどう把握する？

*展開アサーション (unwinding assertion)*: 最後の展開の後に `assert(!(n > 1))` を挿入

#grid(columns: (1.3fr, 1fr), gutter: 1em)[
#csize(11pt)[
```c
// ...
    if (n > 1) { // iter 3
      // Body
      if (n > 1) { // iter 4
        // Body
        assert(!(n > 1)); // Unwinding
                          // assertion
      }
    }
// ...
```
]
][
このアサーションが落ちなければ，ループは4回以内と*保証*できる

#v(0.5em)
あるいは，`!(n > 1)` を*モニター*するだけ（落ちても継続）という方針も可能
]

== 展開アサーション vs モニター

#grid(columns: (1fr, 1fr), gutter: 1.5em)[
*展開アサーション*

- Pros: `cond` が最終的に成り立ったこと，すなわちループ回数が $k$ 回以下なことを保証できる
- Cons: 必要な展開回数 $k$ が非常に大きくなるケースがある
][
*モニター*

- Pros: 必要な $k$ が非常に大きい場合でも，違反を検知しつつプログラム全体の検証ができる
- Cons: `cond` が成り立たないままループを抜ける違反ケース（元のプログラムでは起こりえない実行）を含んでしまう
]

== 補足

#v(1em)
*補足: Depth-based unwinding*

実行ステップ数ベースでの制限も可能．ただしステップ単位はCBMC内部のグラフ上の命令であり，非直感的であまり推奨されない

#v(0.5em)
*補足: ループ以外（再帰・`goto`）*

`while` 含めいずれもガード付き `goto` に正規化され，CBMCは統一的に展開する

== Safety記述

検証したい任意のSafetyは，手動でアサートを入れることで検証可能

```c
while (n > 1) {
  if (n % 2 != 0) n -= 1;
  cnt += 1;
  n /= 2;
}
assert(n == 1);
assert(cnt > 0);
```

#v(0.5em)
さらに以下はCBMCが*自動で*アサーションを生成可能:

#grid(columns: (1fr, 1fr), gutter: 1em)[
- 配列外参照
- illegal pointer deref
- メモリリーク
- 0除算
][
- NaN
- オーバーフロー／アンダーフロー
- type cast エラー
- 未定義のshift演算
]

== 非決定性の挿入

実用的には，以下のような*非決定的な計算*を含むプログラムを検証したい:

- プログラム引数や関数の引数
- ローカル変数や `alloc` で確保されたメモリの初期値
- `extern` 変数の初期値
- 非決定的な値を返す関数の戻り値

#v(0.5em)
関数の引数を非決定的な値のまま検証できれば，*関数単位で独立して検証*し，組み上げることもできる

#v(0.5em)
→ CBMCでは `nondet_` というPrefixを持つ関数を宣言することで非決定性を挿入できる

== Example 6.3, 6.4: 配列の全要素チェック

$forall i in [0, 100) , a_i = 0$ を保証する二通りの方法#footnote[Huisman & Wijs (2023), Fig. 6.16(a)・6.17, p. 128 を基に作成]

#grid(columns: (1fr, 1.3fr), gutter: 1em)[
```c
int a[100];
for (int i = 0; i < 100; i++)
  assert(a[i] == 0);
```
][
```c
int nondet_int();
int a[100], result;

result = nondet_int();
__CPROVER_assume(
  result >= 0 && result < 100);
assert(a[result] == 0);
```
]

#v(0.5em)
右: `nondet_int()` が生成する*任意の* `result` のうち，`__CPROVER_assume(cond)` を満たすものだけに制限したとき，`assert` が必ず成功することを検証する

== Example 6.5 / 参照透過な非決定関数

*Generator Tips*#footnote[Huisman & Wijs (2023), Fig. 6.18, p. 129 を基に一般化]: 特定条件を満たす任意の変数はこの形で表現すると便利

```c
int valid_number_generator() {
  int result = nondet_int();
  __CPROVER_assume(p(result)); // any limitations
  return result;
}
```

#v(0.5em)
*参照透過な非決定関数*

- `nondet_` は任意の非決定性を想定（e.g. 乱数）
- `__CPROVER_uninterpreted_` Prefixの関数は，非決定的だが*参照透過*な任意の関数を想定（e.g. 任意のhash関数）
  - 決定的だが任意の関数 $f$ への検証で，ありえないケースを除外できる
  - 「hash関数が呼ぶたびに違う値を返すときに起こるバグ」は考えなくてよい

== Further Reading

今回はBMCとして*SAT*に帰着するものを扱ったが，*SMT*（量化子なし一階述語論理式の充足可能性問題）に帰着するものもある

= 試してみた（CBMC実機）

== 最初の例: 展開アサーション

#grid(columns: (1fr, 1.4fr), gutter: 1em)[
#csize(12pt)[
```c
int main() {
  int n = 22;
  int cnt = 0;
  while (n > 1) {
    if (n % 2 != 0) n -= 1;
    cnt += 1;
    n /= 2;
  }
  assert(n == 1);
  assert(cnt > 0);
  return 0;
}
```
]
][
#csize(11pt)[
```console
$ cbmc example-cbmc1.c --unwind 4
[main.unwind.0] line 5 unwinding assertion
                loop 0: FAILURE
[main.assertion.1] line 11 n == 1: SUCCESS
[main.assertion.2] line 12 cnt > 0: SUCCESS
VERIFICATION FAILED

$ cbmc example-cbmc1.c --unwind 5
[main.overflow.1] ... : SUCCESS
[main.overflow.2] ... : SUCCESS
[main.assertion.1] line 11 n == 1: SUCCESS
[main.assertion.2] line 12 cnt > 0: SUCCESS
VERIFICATION SUCCESSFUL
```
]
]

- unwind 4: 展開数が不足し，unwinding assertion が落ちる
- unwind 5: 十分な展開数で，すべてのアサート（自動生成含む）が通ることが保証される

== `__CPROVER_uninterpreted` を使う例

#grid(columns: (1fr, 1.3fr), gutter: 1em)[
#csize(9.5pt)[
```c
int __CPROVER_uninterpreted_gen_n();

int log2(int n) {
  int cnt = 0;
  while (n > 1) {
    if (n % 2 != 0) n -= 1;
    cnt += 1;
    n /= 2;
  }
  assert(n == 1);
  return cnt;
}

int main() {
  int n1 = __CPROVER_uninterpreted_gen_n();
  int n2 = __CPROVER_uninterpreted_gen_n();
  int cnt1 = log2(n1); assert(cnt1 >= 0);
  int cnt2 = log2(n2); assert(cnt2 >= 0);
  assert(cnt1 == cnt2);
  return 0;
}
```
]
][
#uncover("2-")[
#csize(9.5pt)[
```console
$ cbmc example-cbmc2.c --unwind 31 --trace
[log2.unwind.0]    loop 0: SUCCESS
[log2.assertion.1] n == 1: FAILURE
[main.assertion.3] cnt1 == cnt2: SUCCESS

Trace for log2.assertion.1:
  return_value_..._gen_n=0
  n1=0
  return_value_..._gen_n$0=0
  n2=0
  ...
VERIFICATION FAILED
```
]
]

- `n1` と `n2` は一致（参照透過性）→ `cnt1 == cnt2` は SUCCESS
#uncover("2-")[
- 実は `n = 0` で `assert(n == 1)` が落ちる（反例トレース付き）
]
]

= Bounded Symbolic Execution

== Background & Goals / Idea

*モチベーションと目標はBMCと同じ*: プログラムに対して実用的にSafetyの保証を与えたい

#v(1em)
*Idea*

*論理的にありえる実行（分岐パターン）*を，制限を使って現実的に網羅する

- 構文的にありえる実行でも，論理的にありえない実行は含まれない

#v(1em)
*CIVL*: Bounded Symbolic Executionをベースとするツールの一つ

（CIVL: Concurrency Intermediate Verification Language）

== Example 6.6: 条件付きSwap

#grid(columns: (1fr, 1.1fr), gutter: 1em)[
#csize(13pt)[
```c
#include <civlc.cvh>

$input int x;
$input int y;

void maxSwap() {
  if (x > y) {
    int t = x;
    x = y;
    y = t;
  }
}
```
]
#text(size: 11pt)[コード: Huisman & Wijs (2023), Fig. 6.19, p. 131]
][
#figure(
  numbering: none,
  image("fig6-20.png", height: 62%),
  caption: text(size: 11pt)[Symbolic state space \ (Huisman & Wijs 2023, Fig. 6.20, p. 131)],
)
]

- `x, y` は値が定まっていないが，`x > y` の真偽それぞれの分岐を網羅
- `x > y` のときは，変数のSwapを捕捉している

== どこが有界？ (Example 6.7)

先の例では `x, y` に制限が全くなくても網羅可能だった．しかし一般には分岐が有限とは限らず，*十分小さくできるだけの制約*を変数に与える必要がある

#grid(columns: (1.2fr, 1fr), gutter: 1em)[
#csize(9.5pt)[
```c
#include <civlc.cvh>

$input int e;
$input int n;

int exponent() {
  int r = 1;
  int i = 0;
  while (i < e) {
    r = r * n;
    i = i + 1;
  }
  return r;
}

void main() {
  int x = exponent();
  $assert(x >= 0);
}
```
]
#text(size: 11pt)[コード: Huisman & Wijs (2023), Fig. 6.21, p. 132]
][
#figure(
  numbering: none,
  image("fig6-22.png", height: 70%),
  caption: text(size: 10pt)[(Huisman & Wijs 2023, Fig. 6.22, p. 133)],
)
]

== Example 6.7: 有界化と検証

`e` に制約がないと，常に `while` を継続するパスが生まれ有限で網羅ができない

#v(0.5em)
*有界化の方法*: 具体値 or 範囲を与える

```c
$input int e = 24;              // 具体値
$assume (23 <= e && e < 46);    // 範囲
```

#v(0.5em)
*このExampleでの検証*

- `n` が負のときに `$assert(x >= 0);` が落ちることが*検出*される
- `$assume(n >= 0);` を加えると，アサートが落ちないことを*検証*できる

== 食事する哲学者の問題 (Example 6.8)

CIVLという名前に*Concurrency*と入るように，並列計算の検証も得意 → デッドロックの検出なども可能

#grid(columns: (1fr, 1fr), gutter: 1em)[
#csize(10.5pt)[
```c
#include <civlc.cvh>

$input int B = 4; // upper bound on n
$input int n;     // # of philosophers
$assume (2 <= n && n <= B);

// fork: on the table ($true)
//       or in a hand ($false)
_Bool forks[n];

void main() {
  $for (int i : 0 .. n - 1)
    forks[i] = $true;
  $parfor (int i : 0 .. n - 1)
    dine(i);
}
```
]
][
#csize(10.5pt)[
```c
void dine(int id) {
  int left = id;
  int right = (id + 1) % n;

  while (1) {
    $when (forks[left])
      forks[left] = $false;
    $when (forks[right])
      forks[right] = $false;
    forks[right] = $true;
    forks[left] = $true;
  }
}
```
]
#text(size: 11pt)[コード: Huisman & Wijs (2023), Fig. 6.23, p. 135]
]

== CIVL Details

*複数の並列計算モデルをサポート*

- OpenMP / OpenCL / CUDA

#v(1em)
*標準で以下をチェック*

- デッドロック
- 0除算
- Illegal Pointer Deref
- 配列外参照

#v(1em)
さらに `$assert` で任意のSafety記述をして検証することもできる

== 参考文献

#text(size: 14pt)[
- Huisman, M., Wijs, A. (2023). _Concise Guide to Software Verification: From Model Checking to Annotation Checking_. Texts in Computer Science. Springer Cham. ISBN 978-3-031-30167-4.（§6.3–6.4）
- Clarke, E.M., Biere, A., Raimi, R., Zhu, Y. (2001). Bounded model checking using satisfiability solving. _Formal Methods in System Design_ 17:7–34.
- CBMC: https://www.cprover.org/cbmc/ （実験は CBMC 6.6.0 を使用）
- CIVL: https://vsl.cis.udel.edu/civl/
]

#focus-slide[
  まとめ: 有界化（ループ展開 / 入力制約）により \ 状態を現実的な範囲に制限し， \ SAT/SMTソルバーで反例の不在＝Safetyを保証する
]
