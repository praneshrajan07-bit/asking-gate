require ["fileinto", "mailbox"];
if header :is "X-Kanzlei" "vertraulich" { fileinto :create "Vertraulich"; stop; }
if header :contains "subject" "Groß" { fileinto :create "Mandanten/Groß"; }
