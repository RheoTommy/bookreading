/* Fig. 10.3 / 10.4 (Huisman & Wijs 2023, pp.226-227) の Point/Line を
   グローバル変数で C に移植したもの．
   moveHorizontal の "assigns ex;" を消すとフレーム問題が再現され，
   stretchLine の ensures が証明できなくなる */
int bx, by; /* begin */
int ex, ey; /* end   */

/*@ requires dx >= 0;
    assigns ex;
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
