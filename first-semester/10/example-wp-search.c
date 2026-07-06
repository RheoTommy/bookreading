/* Fig. 10.6 / 10.7 (Huisman & Wijs 2023, p.231) の search．
   本の assigns a[0..length-1] は過大なので \nothing に直している */
typedef enum _bool { false = 0, true = 1 } bool;

/*@ requires \valid(a + (0..(length-1)));
    requires a != \null && 0 < length;
    assigns \nothing;
    ensures \result == true ==>
            \exists integer i; 0 <= i < length && a[i] == val;
*/
bool search(int* a, int val, int length)
{
  bool found = false;
  int i = 0;
  /*@
  loop invariant found ==>
      (\exists integer j; 0 <= j < i && a[j] == val);
  loop invariant 0 <= i <= length;
  loop assigns found, i;
  loop variant length - i;
  */
  while (i < length && !found)
  {
    if (a[i] == val) { found = true; }
    i++;
  }
  return found;
}
