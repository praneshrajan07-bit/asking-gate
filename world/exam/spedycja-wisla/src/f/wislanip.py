# sprawdzanie NIP, uzywane przez baze danych (funkcja kontrola_nip)
W = (6, 5, 7, 2, 3, 4, 5, 6, 7)
def dobry(nip):
    c = [int(x) for x in nip if x.isdigit()]
    return len(c) == 10 and sum(a * b for a, b in zip(W, c)) % 11 == c[9]
