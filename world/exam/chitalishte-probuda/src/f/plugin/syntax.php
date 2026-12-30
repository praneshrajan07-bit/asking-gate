<?php
/** нови книги от каталога на библиотеката */
class syntax_plugin_nalichni extends DokuWiki_Syntax_Plugin {
    public function getType() { return 'substition'; }
    public function getPType() { return 'block'; }
    public function getSort() { return 305; }
    public function connectTo($mode) { $this->Lexer->addSpecialPattern('\{\{nalichni>\d+\}\}', $mode, 'plugin_nalichni'); }
    public function handle($match, $state, $pos, Doku_Handler $handler) { return (int) substr($match, 11, -2); }
    public function render($format, Doku_Renderer $r, $n) {
        if ($format !== 'xhtml') return false;
        $r->nocache();
        $l = array_slice(file('/srv/biblioteka/katalog.001'), -$n);
        $r->doc .= '<ul class="novi">';
        foreach (array_reverse($l) as $x) { $c = explode('|', iconv('CP1251', 'UTF-8', rtrim($x))); $r->doc .= '<li>' . hsc($c[1]) . ': ' . hsc($c[2]) . '</li>'; }
        $r->doc .= '</ul>'; return true;
    }
}
