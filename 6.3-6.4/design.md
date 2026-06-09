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

