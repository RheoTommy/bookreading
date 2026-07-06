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
