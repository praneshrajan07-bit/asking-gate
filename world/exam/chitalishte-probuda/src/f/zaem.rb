#!/usr/bin/ruby
# encoding: utf-8
# заемане - вика се от уеб сървъра
Encoding.default_external = 'utf-8'
require 'cgi'
require 'chitalishte/danni'
c = CGI.new
h = ->(s) { CGI.escapeHTML(s.to_s) }
def param(c, n) c[n].to_s.dup.force_encoding('utf-8') end
o = +''
if c.request_method == 'POST'
  inv, chit = param(c, 'inv'), param(c, 'chitatel')
  k = Danni.katalog.find { |r| r[0] == inv }
  if k.nil? || !Danni.chitateli.key?(chit) then o << 'Няма такава книга или читател'
  elsif Danni.zaemane.any? { |z| z[0] == inv && z[4] == '' } then o << 'Книгата е заета'
  else
    s = Danni.zaemi(inv, chit, Date.parse(param(c, 'data')))
    o << "Записано: #{h[k[1]]}, „#{h[k[2]]}“ за #{h[Danni.chitateli[chit]]}, срок #{s.strftime('%d.%m.%Y')} г."
  end
elsif param(c, 'tyrsi') != ''
  t = param(c, 'tyrsi').downcase
  Danni.katalog.each { |r| o << "#{h[r[0]]}: #{h[r[1]]} - #{h[r[2]]}<br>\n" if "#{r[1]} #{r[2]}".downcase.include?(t) }
elsif param(c, 'chitatel') != ''
  n = param(c, 'chitatel'); k = Danni.katalog.to_h { |r| [r[0], r] }
  o << "<h1>#{h[Danni.chitateli[n]]}</h1>\n"
  Danni.zaemane.each { |z| o << "#{h[k[z[0]][2]]}, до #{Date.parse(z[3]).strftime('%d.%m.%Y')}<br>\n" if z[1] == n && z[4] == '' }
else
  o << '<form method="post"><input name="inv"><input name="chitatel"><input name="data" type="date"><button>Запиши</button></form>'
end
c.out('type' => 'text/html', 'charset' => 'utf-8') { o }
