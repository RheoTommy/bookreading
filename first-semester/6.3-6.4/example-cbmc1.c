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