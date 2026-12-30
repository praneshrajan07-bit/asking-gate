/* controleletter, zoals de oude AS/400 hem maakte */
char haven_letter(const char *art, int aantal) {
    static const char a[] = "ABCDEFGHJKLMNPRSTVWXYZ2";
    unsigned long s = (unsigned long)aantal * 7;
    int i;
    for (i = 0; art[i]; i++) s = s * 31 + (unsigned char)art[i];
    return a[s % 23];
}
