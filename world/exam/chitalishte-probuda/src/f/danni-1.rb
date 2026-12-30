# encoding: utf-8
# данни на библиотеката: каталог, читатели, заемания. всички файлове са в windows-1251 (от старата програма)
require 'date'
module Danni
  D = '/srv/biblioteka'
  module_function
  def red(f) File.readlines("#{D}/#{f}", encoding: 'windows-1251:utf-8').map { |l| l.chomp.split('|', -1) } end
  def katalog() red('katalog.001') end                          # инв | автор | заглавие | сигнатура
  def chitateli() red('chitateli.dat').to_h { |r| [r[0], r[1]] } end
  def zaemane() red('zaemane.dat') end                          # инв | читател | взета | срок | върната
  def srok(vzeta) vzeta + 20 end
  def zaemi(inv, chit, vzeta)
    s = srok(vzeta)
    File.open("#{D}/zaemane.dat", 'a:windows-1251') { |f| f.flock(File::LOCK_EX); f.puts [inv, chit, vzeta, s, ''].join('|') }
    s
  end
end
