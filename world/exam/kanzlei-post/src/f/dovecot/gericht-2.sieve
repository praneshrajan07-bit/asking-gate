require ["fileinto", "mailbox", "copy", "vnd.dovecot.pipe"];
# Post vom Gericht: Frist herausziehen, eigener Ordner
if address :domain :matches "from" ["*.justiz.example", "ejustiz.example"] {
    pipe :copy "frist";
    fileinto :create "Gericht";
    stop;
}
