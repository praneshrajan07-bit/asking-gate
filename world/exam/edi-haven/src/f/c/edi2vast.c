/* edi2vast 1.6 - bestelling naar vaste breedte */
#include <popt.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
char haven_letter(const char *art, int aantal);
int main(int argc, const char **argv) {
    char *lev = NULL, seg[512], order[32] = "", art[32] = "", soort = 'B';
    int c, n = 0, regels = 0;
    struct poptOption o[] = { {"lev", 'l', POPT_ARG_STRING, &lev, 0, "leverancier", "NAAM"}, POPT_AUTOHELP POPT_TABLEEND };
    poptContext p = poptGetContext(NULL, argc, argv, o, 0);
    while (poptGetNextOpt(p) >= 0) ;
    if (!lev) { fputs("edi2vast: --lev ontbreekt\n", stderr); return 2; }
    while ((c = getchar()) != EOF) {
        if (c == '\n' || c == '\r') continue;
        if (c != '\'') { if (n < 511) seg[n++] = (char)c; continue; }
        seg[n] = 0; n = 0;
        if (!strncmp(seg, "BGM+230+", 8)) { soort = 'A'; snprintf(order, sizeof order, "%s", seg + 8); }
        else if (!strncmp(seg, "BGM+220+", 8)) { soort = 'B'; snprintf(order, sizeof order, "%s", seg + 8); }
        else if (!strncmp(seg, "LIN+", 4)) { char *q = strchr(seg + 4, '+'); snprintf(art, sizeof art, "%s", q ? q + 1 : ""); }
        else if (!strncmp(seg, "QTY+21:", 7)) {
            int aantal = atoi(seg + 7);
            printf("%c%-10s%-12s%-14s%06d%c\n", soort, lev, order, art, aantal, haven_letter(art, aantal)); regels++;
        }
    }
    poptFreeContext(p);
    return regels ? 0 : 3;
}
