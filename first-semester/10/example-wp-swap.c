/* Fig. 10.2 (Huisman & Wijs 2023, p.223) を実行可能な形に補ったもの */
int x, y;

/*@ assigns x, y;
    ensures x == \old(y) && y == \old(x);
*/
void swap() {
  int t = x;
  x = y;
  y = t;
}
