/* Fig. 10.5 / 10.7 (Huisman & Wijs 2023, pp.230-231) の thirdPower */
/*@ requires n >= 0;
    assigns \nothing;
    ensures \result == n * n * n;
*/
int thirdPower(int n)
{
  int u = 0;
  int v = 1;
  int w = 6;
  int k = 0;
  /*@
  loop invariant 0 <= k <= n;
  loop invariant u == k * k * k;
  loop invariant v == 3 * k * k + 3 * k + 1;
  loop invariant w == 6 * (k + 1);
  loop assigns k, u, v, w;
  loop variant n - k;
  */
  while (k < n)
  {
    u = u + v;
    v = v + w;
    w = w + 6;
    k = k + 1;
  }
  return u;
}
