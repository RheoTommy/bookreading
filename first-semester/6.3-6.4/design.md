# Bounded Model Checking（有界モデル検査）

注意: 一部内容を前後している，一部省略がある

## Background

* ランタイム検証はソフトウェアの正しさを保証するものではない
  * 特定の実行においてのみ起こるバグを見落とし得る
* かといって完全な保証には完全な状態空間の探索が必要で，現実的ではない

現実的な範囲で，**正しさを保証できる**手法が欲しい

## Goal

ソフトウェア（ソースコード）に対して，**状態を制限することで**必要な範囲で**正しさを保証する**

これをBounded Model Checking (有界モデル検査)という

## Idea

現実的に網羅可能な程度に状態を制限することで，制限されたプログラムにて正しさを検証する

（まず数学的に議論するために，クリプキ構造に対して考える）

1. クリプキ構造$K$に対して，LTL式$\phi$を，長さ$k$のパスで検証する
2. 以下の条件を満たすまで，$k$を大きくして再試行
   1. 反例が出た：$\phi$が保証されないパスがわかった
   2. $k$が十分大きくなった：必要な保証（十分な$k$の元で$K \vDash \phi$）を得た
      1. 何をもって十分大きいとするの？：クリプキ構造の例だとわかりにくいが，具体的なツール(CBMC)だと判断指標がある

クリプキ構造$K$に対するLTL式$\phi$の有限パス長$k$での検査は，SATに帰着する（後述）

### 補足: SATとは？

充足可能性問題．原子命題集合${p_i}$からなる論理式$\psi$が真になるような${p_i}$への真偽値の割り当てが存在するか？
NP完全で多項式時間で解けない（と予想されている）（cf. $P \neq NP$問題）が，実用上はそこそこ大きい$N$に対しても動作するソルバーがある．

e.g. MiniSatなど

### 注: SafetyとLiveness

**本章ではSafetyのみを扱う**

理由：
1. 具体的なツールCBMCがSafetyチェックしか提供していないから
2. Livenessの保証が難しいから（不可能ではない）
   * Safetyは反例が有限だから，有限の範囲で反例が無いことを示せばよい
   * Livenessは反例が無限だから，反例の不存在を示しにくい

BMC一般ではLivenessも検証できるらしい．

参考: Clarke EM, Biere A, Raimi R, Zhu Y (2001) Bounded model checking using satisfiability
solving. Formal Methods Syst Design 17:7–34

## クリプキ構造$K$への検証をSATに帰着する

目標: クリプキ構造$K$に対するSafety$\phi$の検証を有限長$k$のパスにおいて検証する

$K$をクリプキ構造，$k$をパスの長さ，$\phi = \rm{G} p$をSafetyを表すLTL式とする．
$p$はAtomicとする

SATベースのBMCは，$\phi$が長さ$k$の$K$のパスに沿って無効である($K \nvDash \phi$)な時のみ充足可能な論理式$[[K, \phi]]_k$を生成する
  * $[[K, \phi]]_k$が偽であることをSATで検証できれば，長さ$k$以下において$K \vDash \phi$を得る
  * 十分な$k$に対して言えれば，実質$K \vDash \phi$とみなす

$\phi$が長さ$k$の$K$のパスに沿って無効である
$\Leftrightarrow$ $\{s_i\} = s_0, s_1, \dots, s_k$ が有効なパス $\land$ $s_i$のいずれかで$\lnot p$が成り立つ
  * ここで$\{s_i\}$の要素数が$k+1$だけど，長さ$k$と呼んでいる

前半を$[[K]]_k$とすると，
$$
[[K]]_k = I(s_0) \land \bigwedge_{i=0}^{k-1} T_{\rightarrow}(s_i, s_{i+1}) 
$$
ただし，
$$
I(s_0) = s_0がKの初期状態なら真 
$$
$$
T_{\rightarrow}(s_i, s_{i+1}) = 遷移(s_i, s_{i+1})があるなら真
$$
と論理式に帰着できる．

また，後半を$[[\phi]]_k$とすると，
$$
[[\phi]]_k = \bigvee_{i=0}^{k} C_{\lnot p}(s_i)
$$
ただし，
$$
C_{\lnot p}(s_i) = 状態s_iにてpが成り立たないなら真
$$
と論理式に帰着できる．
  * Note: 本文だと$\bigvee_{i=0}^{k-1} C_{\lnot p}(s_i)$となっていたが，誤植っぽい

2つを合わせて，$[[K,\phi]]_k = [[K]]_k \land [[\phi]]_k$とすれば，**有限の論理式を得られた**

あとはこれをSATソルバーに入れて，充足可能かを確認すればよい

### Example 6.2

<!-- pp.122-123 -->

2bitカウンターを例に，SATへの帰着を試す

2bitカウンターを$count=ba_(2)$と表し，$s.a, s.b$と参照する

遷移$s \rightarrow s'$が有効$\Leftrightarrow (s'.a \Leftrightarrow \lnot s.a) \land (s'.b \Leftrightarrow s.a \oplus s.b)$

初期状態$ba = 00$から，$ba = 11$に長さ2($\{s_0, s_1, s_2\}$)で到達可能か検証をする（$ba = 11$に到達しない，というSafety $\rm{G} \lnot ba = 11$）
  * $I(s_0) = \lnot a_0 \land \lnot b_0$
  * $T_{\rightarrow}(s_i, s_{i+1}) = (a_{i+1} \Leftrightarrow \lnot a_i) \land (b_{i+1} \Leftrightarrow (a_i \oplus b_i))$
  * $C_{\lnot p}(s_i) = s_i.a = 1 \land s_i.b = 1$
より，
$$
\begin{aligned}
[[K,\phi]]_2 = \;
& \underbrace{\lnot a_0 \land \lnot b_0}_{I(s_0)} \\
\land\; & \underbrace{(a_1 \Leftrightarrow \lnot a_0) \land \big(b_1 \Leftrightarrow (a_0 \oplus b_0)\big)}_{T_\rightarrow(s_0,\,s_1)} \\
\land\; & \underbrace{(a_2 \Leftrightarrow \lnot a_1) \land \big(b_2 \Leftrightarrow (a_1 \oplus b_1)\big)}_{T_\rightarrow(s_1,\,s_2)} \\
\land\; & \underbrace{(a_0 \land b_0) \lor (a_1 \land b_1) \lor (a_2 \land b_2)}_{[[\phi]]_2}
\end{aligned}
$$
で得られた論理式をSATソルバーで検証すると，これを充足するものがない．
よって到達不可能である．

$k=3$では充足するものがある．

## CBMC

先の例は，BMCの考え方と仕組みをクリプキ構造に対して説明したものだった

Cプログラムに対するBMCツールとして，CBMCというものがあり，以降はこれについて説明をする

### 注意

* CBMCはCプログラムから直接SAT論理式を作る
  * クリプキ構造を経由しない
    * 先の例はあくまで考え方であって，CBMCが直接利用するアルゴリズムではない
  * 具体的にどう変換するかは説明されていない

### Goal

Cプログラムに対して，状態の制限された有限の実行で終わるプログラムに変換し，SATに帰着してSafetyを検証する

説明すること：
* 状態を制限し有限の実行で終わるプログラムに変換する方法
* Safety検証を組み込む方法

説明しないこと：
* SATへの帰着方法

### 有限化のアイデア: ループ展開

クリプキ構造の例では，**実行パスの長さ$k$**で制限をかけていた

Cプログラムにおいて，このパスの長さは自明ではない
* 何をもって1単位の実行なのか自明でない
* 1単位の実行が分かったとしてプログラムのどこまでが網羅的に検証されたか自明でない
  * 以下のプログラムで実行パスの長さが10以下とは，どんな場合か？
```c
int n = 22;
int cnt = 0;

while (n > 1) {
  if (n % 2 != 0) n -= 1;
  cnt += 1;
  n /= 2;
}
```

<!-- p.124, Fig 6.12, 6.13より改変 -->

ループを定数回に制限して展開したプログラムなら，直感的に分析しやすい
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
上のコードは，ループが高々4回に制限されたコード

このコードなら4ループ以下のすべての場合を検証していると直感的にわかる

CBMCでは，このループ展開回数を$k$としている
  * この$k$はCBMCが自動で導出したり，手動で設定したりする
  * 手動設定時，標準ではすべてのループに同じ$k$を使う
    * 個別調整も可能

#### $k$が十分であることをどうやって把握する？

展開アサーションを利用する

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

        assert(!(n > 1)) // Unwinding assertion
      }
    }
  }
}
```

このアサーションが落ちなければ，ループは4回以内と保証できる

あるいは，アサーションの代わりに`!(n > 1)`かどうかをモニターするだけという方針も可能

* 展開アサーション
  * Pros: `cond`が最終的に成り立ったこと，すなわちループ回数が$k$回以下なことを保証できる
  * Cons: 必要な展開回数$k$が非常に大きくなるケースがある
* モニター
  * Pros: 必要な$k$が非常に大きい場合でも，違反ケースを検知しつつプログラム全体の検証ができる
  * Cons: `cond`が成り立たないままループを抜ける違反ケース（元のプログラムでは起こりえないケース）を含んでしまう

#### 補足: Depth-based unwinding

CBMCでも，実は実行ステップ数ベースでの制限が可能

ステップ単位はCBMCの持つグラフ上の命令になるので，非直感的であまり推奨されていない

#### 補足: ループ以外の扱い

* 再帰
* `goto`

`while`含めていずれもガード付き`goto`に正規化でき，CBMCは統一的に展開している

### Safety記述

プログラムに対して検証したい任意のSafetyは，手動でアサートを入れることで検証可能である

```c
int n = 22;
int cnt = 0;

while (n > 1) {
  if (n % 2 != 0) n -= 1;
  cnt += 1;
  n /= 2;
}

assert(n == 1);
assert(cnt > 0);
```

以下のケースに対しては，CBMCが自動でアサーションを生成可能である
* 配列外参照
* illegal pointer deref
* メモリリーク
* 0除算
* NaN
* オーバーフロー，アンダーフロー
* type cast エラー
* 未定義のshift演算

### 非決定性の挿入

実用的な検証では，以下のような非決定的な計算を含んだプログラムを検証したい
* プログラム引数や関数の引数
* ローカル変数やallocで確保されたメモリの初期値
* `extern`変数の初期値
* 非決定的な値を返す関数の戻り値

関数の引数を非決定的な値のまま検証できれば，関数単位で独立して検証し，組み上げることもできる

CBMCでは，`nondet_`というPrefixを持つ関数を宣言することで非決定性を挿入できる

#### Example 6.3, 6.4

<!-- p.128, Fig 6.17 -->

$\forall i \in \[0, 100\), a_i = 0$を保証する二通りの方法

```c
int a[100];
for (int i = 0; i < 100; i++) assert(a[i] == 0);
```

```c
int nondet_int();
int a[100], result;

result = nondet_int();
__CPROVER_assume(result >= 0 && result < 100);
assert(a[result] == 0);
```
非決定的関数`nondet_int()`によって生成される任意の`result`のケースについて，`__CPROVER_assume(cond)`を満たすものだけに制限したとき，`assert(a[result] == 0)`が必ず成功することを検証する

#### Example 6.5: Generator Tips

<!-- p.129 Fig 6.17より改変 -->

```c
int valid_number_generator() {
  int result = nondet_int();
  __CPROVER_assume(p(result)); // any limitations
  return result;
}
```

特定条件を満たす任意の変数をこの関数で表現すると便利

#### 非決定的な参照透過関数の挿入

`nondet_`は任意の非決定性を想定する(e.g. 乱数)

`__CPROVER_uninterpreted_`をPrefixに持つ名前の関数を指定すると，非決定的だけど参照透過な任意の関数を想定できる(e.g. 任意のhash関数)

決定的だけど任意の関数`f`に対して検証したいとき，`__CPROVER_uninterpreted_`を使うとありえないケースを除外できる
  * hash関数が呼ぶたびに違う値を返す時に起こるバグ，は考える必要がない

## Further Reading

今回はBMCとしてSATに帰着するものを扱ったが，SMT（量化子なし一階述語論理式の充足可能性問題）に帰着するものもある

### 試してみた

#### 最初の例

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

```console
 cbmc example-cbmc1.c --unwind 4
CBMC version 6.6.0 (cbmc-6.6.0) 64-bit x86_64 linux
Type-checking example-cbmc1
file example-cbmc1.c line 11 function main: function 'assert' is not declared
Generating GOTO Program
Adding CPROVER library (x86_64)
Removal of function pointers and virtual functions
Generic Property Instrumentation
Starting Bounded Model Checking
Passing problem to propositional reduction
converting SSA
Running propositional reduction
SAT checker: instance is SATISFIABLE

** Results:
example-cbmc1.c function main
[main.unwind.0] line 5 unwinding assertion loop 0: FAILURE
[main.overflow.1] line 6 arithmetic overflow on signed - in n - 1: SUCCESS
[main.overflow.2] line 7 arithmetic overflow on signed + in cnt + 1: SUCCESS
[main.assertion.1] line 11 assertion n == 1: SUCCESS
[main.assertion.2] line 12 assertion cnt > 0: SUCCESS

** 1 of 5 failed (2 iterations)
VERIFICATION FAILED
```

```console
 cbmc example-cbmc1.c --unwind 5
CBMC version 6.6.0 (cbmc-6.6.0) 64-bit x86_64 linux
Type-checking example-cbmc1
file example-cbmc1.c line 11 function main: function 'assert' is not declared
Generating GOTO Program
Adding CPROVER library (x86_64)
Removal of function pointers and virtual functions
Generic Property Instrumentation
Starting Bounded Model Checking

** Results:
example-cbmc1.c function main
[main.overflow.1] line 6 arithmetic overflow on signed - in n - 1: SUCCESS
[main.overflow.2] line 7 arithmetic overflow on signed + in cnt + 1: SUCCESS
[main.assertion.1] line 11 assertion n == 1: SUCCESS
[main.assertion.2] line 12 assertion cnt > 0: SUCCESS

** 0 of 4 failed (1 iterations)
VERIFICATION SUCCESSFUL
```

unwind 4だと展開数が不足してunwinding assertionが落ちることが確認できる

unwind 5だと十分な展開数であり，かつすべてのアサート（自動生成を含む）が通ることが保証される

#### `__CPROVER_uninterpreted`を使う例

以下のコードの`n1`と`n2`は一致する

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

    int cnt1 = log2(n1);
    assert(cnt1 >= 0);
    int cnt2 = log2(n2);
    assert(cnt2 >= 0);

    assert(cnt1 == cnt2);
    return 0;
}
```

実は`n=0`で落ちる

```console
 cbmc example-cbmc2.c --unwind 31 --trace
CBMC version 6.6.0 (cbmc-6.6.0) 64-bit x86_64 linux
Type-checking example-cbmc2
file example-cbmc2.c line 12 function log2: function 'assert' is not declared
Generating GOTO Program
Adding CPROVER library (x86_64)
Removal of function pointers and virtual functions
Generic Property Instrumentation
Starting Bounded Model Checking
Passing problem to propositional reduction
converting SSA
Running propositional reduction
SAT checker: instance is SATISFIABLE
Building error trace
Running propositional reduction
SAT checker: instance is UNSATISFIABLE

** Results:
example-cbmc2.c function log2
[log2.unwind.0] line 6 unwinding assertion loop 0: SUCCESS
[log2.overflow.1] line 7 arithmetic overflow on signed - in n - 1: SUCCESS
[log2.overflow.2] line 8 arithmetic overflow on signed + in cnt + 1: SUCCESS
[log2.assertion.1] line 12 assertion n == 1: FAILURE

example-cbmc2.c function main
[main.assertion.1] line 21 assertion cnt1 >= 0: SUCCESS
[main.assertion.2] line 23 assertion cnt2 >= 0: SUCCESS
[main.assertion.3] line 25 assertion cnt1 == cnt2: SUCCESS

Trace for log2.assertion.1:

State 13 file example-cbmc2.c function main line 17 thread 0
----------------------------------------------------
  return_value___CPROVER_uninterpreted_gen_n=0 (00000000 00000000 00000000 00000000)

State 14 file example-cbmc2.c function main line 17 thread 0
----------------------------------------------------
  n1=0 (00000000 00000000 00000000 00000000)

State 17 file example-cbmc2.c function main line 18 thread 0
----------------------------------------------------
  return_value___CPROVER_uninterpreted_gen_n$0=0 (00000000 00000000 00000000 00000000)

State 18 file example-cbmc2.c function main line 18 thread 0
----------------------------------------------------
  n2=0 (00000000 00000000 00000000 00000000)

State 23 file example-cbmc2.c function main line 20 thread 0
----------------------------------------------------
  n=0 (00000000 00000000 00000000 00000000)

State 25 file example-cbmc2.c function log2 line 4 thread 0
----------------------------------------------------
  cnt=0 (00000000 00000000 00000000 00000000)

Violated property:
  file example-cbmc2.c function log2 line 12 thread 0
  assertion n == 1
  n == 1



** 1 of 7 failed (2 iterations)
VERIFICATION FAILED
```

# Bounded Symbolic Execution

注意: 一部内容を前後している，一部省略がある

## Backgroud & Goals

モチベーションと目標はBMCと同じ

プログラムに対して実用的にSafetyの保証を与えたい

## Idea

論理的にありえる実行（分岐パターン）を，制限を使って現実的に網羅する
  * 構文的にありえる実行（分岐パターン）でも，論理的にありえない実行は含まれない

## CIVL

Bounded Symbolic Executionをベースとするツールの一つとして，CIVLを紹介する

CIVL: Concurrency Intermediate Verification Language

### Example 6.6

例を見るのがもっとも手っ取り早い

<!-- p.131 Fig 6.19 -->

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

上記のコード（CIVL-C）に対するSymbolic Executionのありうる探索パスは以下の通りになる

![p.131 Fig 6.20](image.png)

`x, y`はいずれも値が定まっていないが，`x > y`が真のときと偽のときの各分岐を網羅している

`x > y`のときは，変数のSwapを捕捉している

### どこが有界？ (Example 6.7)

先の例では`x, y`に制限が全くなくても網羅可能だった

一般には分岐が有限とは限らないので，これを十分小さくできるだけの制約を変数に与える必要がある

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

<!-- p.132 Fig 6.21 -->

上記のコードにおいて，`e`に制約がないと，常に`while`の継続するパスが生まれ有限で網羅ができない

![p.133 Fig 6.22](image-1.png)

例として，`e`の具体値を`$input int e = 24;`と与えたり，`$assume(23 <= e && e < 46);`と制約を与えたりすると検証可能になる．

このExampleでは，`n`が負のときに`$assert(x >= 0);`が落ちることが検出され，`$assume(n >= 0);`でアサートが落ちないことを検証できる

### 食事する哲学者の問題(Example 6.8)

CIVLという名前にConcurrentと入るように，並列計算の検証も得意である

食事する哲学者の問題を例に，デッドロックの検出なども可能

```c
#include <civlc.cvh>

$input int B = 4;   // upper bound on number of philosophers
$input int n;       // number of philosophers
$assume (2 <= n && n <= B);

// Each fork will be on the table ($true)
// or in a hand ($false).
_Bool forks[n];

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

void main() {
    $for (int i : 0 .. n - 1)
        forks[i] = $true;

    $parfor (int i : 0 .. n - 1)
        dine(i);

}
```

<!-- pp.135 Fig 6.23 -->

### CIVL Details

複数の並列計算モデルをサポートする
* OpenMP
* OpenCL
* CUDA

また，標準で以下をチェックし，
* デッドロック
* 0除算
* Illegal Pointer Deref
* 配列外参照

`$assert`で任意のSafety記述をして検証することもできる
