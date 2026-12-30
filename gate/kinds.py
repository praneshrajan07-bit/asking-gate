"""What a file is, judged by one question: does it run, or does it decide what runs or who is in charge?"""
import os, re

CODE_EXT = {'.php','.phtml','.php3','.php4','.php5','.php7','.php8','.phar','.inc','.module','.py','.pyc','.pyo','.pyw','.pth','.pl','.pm','.rb',
            '.js','.mjs','.cjs','.node','.sh','.bash','.lua','.so','.jar','.war','.class','.jsp','.cgi','.fcgi','.wasm','.ps1','.exe','.dll','.pkl','.pickle','.joblib'}
SETTING_EXT = {'.conf','.cnf','.ini','.cfg','.toml','.yaml','.yml','.env','.service','.timer','.socket','.properties','.htaccess'}
SETTING_NAME = {'.htaccess','.user.ini','.env','.npmrc','.my.cnf','.pgpass','.netrc','pyvenv.cfg'}
# What starts by itself. Nobody opens these by name until they are missed, so people.jobs() puts every one of them on the list at the start.
STARTS = re.compile(r'^/(etc/(cron|anacrontab|at\.|systemd/|init\.d/|rc[.\dS]|inittab|update-motd|ld\.so\.conf)|var/spool/(cron|at)/|usr/(local/)?lib/systemd/|lib/systemd/|(root|home/[^/]+)/\.config/(systemd|autostart))')
# What grants rights or works in every program. An honest firm does change these, so they are asked like the rest, whatever stands in them.
POWER = re.compile(r'^/(etc/(profile|bash|zsh|environment|ld\.so\.preload|pam\.d/|pam\.conf|security/|sudoers|apt/|udev/|logrotate|X11/|xdg/|NetworkManager/|network/if|dhcp/|modules|modprobe|skel/|ssh/|login\.defs|nologin|securetty|shells|nsswitch)|'
                   r'(root|home/[^/]+)/\.(bash|profile|zsh|ssh/))')
LOGIN_KEY = re.compile(rb'^\s*(?:[\w\-="\x27,./*: ]+\s)?(ssh-(rsa|dss|ed25519)|ecdsa-sha2-\S+|sk-\S+)\s+AAAA', re.M)
IDENTITY = {'/etc/passwd','/etc/shadow','/etc/group','/etc/gshadow','/etc/subuid','/etc/subgid','/etc/passwd-','/etc/shadow-','/etc/group-','/etc/gshadow-','/etc/subuid-','/etc/subgid-','/etc/.pwd.lock','/etc/hosts','/etc/resolv.conf','/etc/hostname','/etc/mtab','/etc/machine-id'}

# One card per maker's program: the words that can neither start anything nor put anybody in charge.
# Everything that is not on the card is asked. (A list of dangerous words was tried first and let a site file through.)
HARMLESS = [
 (re.compile(r'^/etc/(timezone|mailname|papersize)$'), re.compile(r'^[\w/+.-]{1,80}$'), None),
 (re.compile(r'^/etc/(locale\.gen|default/locale|locale\.conf)$'), re.compile(r'^((LANG|LANGUAGE|LC_\w+)\s*=\s*)?"?[\w.@:-]{1,80}"?(\s+[\w-]{1,20})?$'), None),
 (re.compile(r'php.*\.ini$|\.user\.ini$'), re.compile(r'^(memory_limit|upload_max_filesize|post_max_size|max_(execution|input)_\w+|max_file_uploads|date\.timezone|display_(startup_)?errors|error_reporting|log_errors|short_open_tag|default_charset|output_buffering|expose_php|precision|session\.(gc_\w+|cookie_\w+|use_\w+|name)|opcache\.(enable|enable_cli|memory_consumption|interned_strings_buffer|max_accelerated_files|revalidate_freq|validate_timestamps))\s*=|^\[\w*\]$', re.I), None),
 (re.compile(r'/fpm/pool\.d/'), re.compile(r'^(pm(\.\w+)?|request_\w+|rlimit_\w+|listen\.(backlog|owner|group|mode))\s*=|^\[www\]$|^php_(admin_)?value\[(memory_limit|upload_max_filesize|post_max_size|max_execution_time)\]', re.I), None),
 (re.compile(r'/nginx/'), re.compile(r'^(server|http|events|location\s*[=~^*]*\s*\S*|if-modified-since.*|listen\s.*|server_name\s.*|index\s[\w. /]*|client_\w+\s.*|gzip\w*\s.*|keepalive\w*\s.*|worker_\w+\s.*|sendfile\s.*|tcp_\w+\s.*|types_hash\w*\s.*|charset\s.*|expires\s.*|(fastcgi|proxy)_(read|send|connect)_timeout\s.*|(fastcgi|proxy)_buffer\w*\s.*|ssl_(protocols|prefer\w*|session\w*|ciphers)\s.*|try_files\s.*|return\s+30[12]\s.*|server_tokens\s.*|multi_accept\s.*|)$', re.I), r'[;{}]'),
 (re.compile(r'/apache2/'), re.compile(r'^(ServerName|ServerAlias|ServerAdmin|Listen|Timeout|KeepAlive\w*|MaxKeepAlive\w*|LogLevel|ErrorLog\s+[^|]*$|CustomLog\s+[^|"]*("?%?\w*"?)$|</?(VirtualHost|IfModule|Directory|Location)\b|DirectoryIndex|(Min|Max)Spare\w*|StartServers|MaxRequest\w*|MaxConnections\w*|ServerLimit|ThreadsPerChild|ServerTokens|ServerSignature|TraceEnable|AddDefaultCharset|Expires\w*)\b', re.I), None),
 (re.compile(r'/mysql/'), re.compile(r'^(max_\w+|innodb_\w+|key_buffer\w*|query_cache\w*|thread_\w+|table_\w+|tmp_table_size|character[-_]set\w*|collation\w*|slow_query\w*|long_query_time|expire_logs_days|sort_buffer\w*|join_buffer\w*|wait_timeout|interactive_timeout|skip[-_]name[-_]resolve)\s*(=|$)|^\[(mysqld|server|mariadbd?|client\w*|embedded|mariadb-[\d.]+)\]$', re.I), None),
 (re.compile(r'/postgresql/.*postgresql\.conf$'), re.compile(r'^(max_\w+|shared_buffers|work_mem|maintenance_work_mem|effective_\w+|wal_\w+|checkpoint_\w+|random_page_cost|log_(?!destination)\w+|datestyle|timezone|lc_\w+|default_\w+|port|cluster_name|ssl|ssl_(cert|key)_file|stats_\w+|autovacuum\w*|min_wal_size)\s*=', re.I), None),
 (re.compile(r'/redis/'), re.compile(r'^(port|timeout|tcp-\w+|databases|save|maxmemory\S*|loglevel|rdb\w*|stop-writes\S*|dbfilename|append\w*|no-append\S*|auto-aof\S*|hash-\S+|list-\S+|set-\S+|zset-\S+|slowlog\S*|latency\S*|hz|lfu-\S+|lazyfree\S*|activerehashing|daemonize|supervised|pidfile|logfile|always-show-logo)\b', re.I), None),
]

# For a program without a card: names and passwords for something on this same machine, plain numbers, yes and no. No path, no command, no foreign address.
_v = r'(?![^\n]*(\$\(|`|[;|&<>]|/|\\.(py|sh|php|so|js)\\b))'
PLAIN = re.compile(r'^\[[\w .:-]{1,40}\]$|^(export\s+)?\w*(pass(word|wd)?|secret|token|user(name)?|db(_?name)?|database|dsn|port|timeout|lang(uage)?|locale|time_?zone|debug|log_?level|currency|title|size|limit|count|days)\s*[=:]\s*(?=[^\n]*$)' + _v
                   + r'(?!(?:[^\n]*\bhost(addr)?=(?!localhost|127\.0\.0\.1|::1)))[^\n]{0,200}$|^(export\s+)?\w*host\s*[=:]\s*["\']?(localhost|127\.0\.0\.1|::1)["\']?$|^[\w.-]+\s*[=:]\s*["\']?(\d{1,9}|true|false|yes|no|on|off)["\']?$', re.I)

def head(path, n=4096):
    try:
        with open(path,'rb') as f: return f.read(n)
    except OSError: return b''

def kind(p, real):
    """p = path on the machine, real = where its bytes are. Returns starts | power | code | setting | data"""
    if p in IDENTITY or STARTS.match(p): return 'starts'
    if POWER.match(p): return 'power'
    base = os.path.basename(p).lower(); ext = os.path.splitext(base)[1]
    h = head(real)
    if h[:4]==b'\x7fELF' or h[:2]==b'#!' or h[:2]==b'MZ' or b'<?php' in h or b'<?=' in h: return 'code'
    if ext in CODE_EXT: return 'code'
    if LOGIN_KEY.search(h) and ext != '.pub': return 'power'                                                     # a list of keys that may log in, wherever it lies
    if h.lstrip().startswith(b'-----BEGIN ') and ext not in ('.conf','.ini'): return 'data'                  # a certificate or key starts nothing
    if ext in ('.txt','.md','.csv','.html','.htm','.css','.png','.jpg','.gif','.svg','.pdf','.log') : return 'data'
    if base in SETTING_NAME or ext in SETTING_EXT or p.startswith('/etc/'): return 'setting'
    return 'data'

def power_lines(p, text, maker_text=None):
    """The statements of a setting that are not the maker's and not known to be harmless. [] = may cross silently."""
    card = next((c for c in HARMLESS if c[0].search(p)), None)
    def parts(t):
        t = re.sub(r'\\\n', ' ', t); L = [re.sub(r'\s+#.*$', '', l).strip() for l in t.splitlines()]
        L = [l for l in L if l and not l.startswith(('#',';','//'))]
        if card and card[2]: L = [x.strip() for x in re.split(card[2], '\n'.join(L)) if x.strip()]
        return [re.sub(r'\s+', ' ', x) for x in L]
    if not card and re.search(r'\.(env|ini|cfg|conf|properties)$|/\.env$|/\.my\.cnf$|/\.pgpass$', p): card = (None, PLAIN, None)
    known = set(parts(maker_text or '')); return [x for x in parts(text) if x not in known and not (card and card[1].match(x))]
