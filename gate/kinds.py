"""What a file is, judged by one question: does it run, or does it decide what runs or who is in charge?"""
import os, re

CODE_EXT = {'.php','.phtml','.php3','.php4','.php5','.php7','.php8','.phar','.inc','.module','.py','.pyc','.pyo','.pyw','.pth','.pl','.pm','.rb',
            '.js','.mjs','.cjs','.node','.sh','.bash','.lua','.so','.jar','.war','.class','.jsp','.cgi','.fcgi','.wasm','.ps1','.exe','.dll','.pkl','.pickle','.joblib'}
SETTING_EXT = {'.conf','.cnf','.ini','.cfg','.toml','.yaml','.yml','.env','.service','.timer','.socket','.properties','.htaccess'}
SETTING_NAME = {'.htaccess','.user.ini','.env','.npmrc','.my.cnf','.pgpass','.netrc','pyvenv.cfg'}
# places whose content starts itself or grants power; an honest service has no reason to ask for them
SELF_START = re.compile(r'^/(etc/(cron|anacrontab|at\.|systemd/|init\.d/|rc[.\dS]|profile|bash|zsh|environment|ld\.so|pam\.d/|security/|sudoers|update-motd|apt/|udev/|logrotate|'
                        r'X11/|xdg/|NetworkManager/|network/if|dhcp/|modules|modprobe|inittab|skel/|ssh/)|var/spool/(cron|at)|usr/(local/)?lib/systemd/|lib/systemd/|'
                        r'(root|home/[^/]+)/\.(bash|profile|zsh|config/(systemd|autostart)|ssh/))')
IDENTITY = {'/etc/passwd','/etc/shadow','/etc/group','/etc/gshadow','/etc/subuid','/etc/subgid','/etc/hosts','/etc/resolv.conf','/etc/hostname','/etc/mtab','/etc/machine-id'}

# lines in a setting that decide what runs or who is in charge (one card per maker's program)
POWER = [
 (re.compile(r'/(php|\.user\.ini)|php.*\.ini$|pool\.d/'), re.compile(r'^\s*(php_(admin_)?(value|flag)\[)?\s*(auto_(pre|ap)pend_file|(zend_)?extension|sendmail_path|allow_url_include|include_path|open_basedir|disable_functions|unserialize_callback|user|group|listen|env\[LD|security\.limit_extensions|php_admin_value)', re.I)),
 (re.compile(r'/nginx/'), re.compile(r'^\s*(load_module|(fastcgi|uwsgi|scgi|proxy|grpc)_pass|fastcgi_param\s+PHP|perl|lua|js_|root|alias|include|user\s|auth_basic|satisfy|allow|deny|sub_filter|add_after_body|add_before_body|mirror)', re.I)),
 (re.compile(r'/apache2/|\.htaccess$'), re.compile(r'^\s*(LoadModule|php_(admin_)?(value|flag)|(Set|Add)(Handler|Type)|ScriptAlias|Alias|DocumentRoot|Action|WSGI|Proxy|Include|RewriteRule|RewriteMap|ExtFilter|User\s|Group\s|AllowOverride|Options.*Exec|SetEnv|Auth|Require|CustomLog\s*"?\|)', re.I)),
 (re.compile(r'/mysql/|\.cnf$'), re.compile(r'^\s*(plugin|init[-_](file|connect)|skip[-_]grant|secure[-_]file|bind[-_]address|!include|user\s*=|unix_socket|local[-_]infile|event[-_]scheduler)', re.I)),
 (re.compile(r'/postgresql/'), re.compile(r"^\s*(shared_preload|session_preload|local_preload|archive_command|restore_command|ssl_passphrase|listen_addresses|dynamic_library|hba_file|local\s|host|include)", re.I)),
 (re.compile(r'/redis/'), re.compile(r'^\s*(loadmodule|include|requirepass|user\s|bind|protected-mode|enable-)', re.I)),
]

def head(path, n=4096):
    try:
        with open(path,'rb') as f: return f.read(n)
    except OSError: return b''

def kind(p, real):
    """p = path on the machine, real = where its bytes are. Returns code | setting | power | data"""
    if p in IDENTITY or SELF_START.match(p): return 'power'
    base = os.path.basename(p).lower(); ext = os.path.splitext(base)[1]
    h = head(real)
    if h[:4]==b'\x7fELF' or h[:2]==b'#!' or h[:2]==b'MZ' or b'<?php' in h or b'<?=' in h: return 'code'
    if ext in CODE_EXT: return 'code'
    if base in SETTING_NAME or ext in SETTING_EXT or p.startswith('/etc/'): return 'setting'
    return 'data'

def power_lines(p, text, maker_text=None):
    """The lines of a setting that differ from the maker's and hold power. None = no card for this format."""
    known = set(l.strip() for l in (maker_text or '').splitlines())
    mine = [l.strip() for l in text.splitlines() if l.strip() and not l.strip().startswith(('#',';','//'))]
    new = [l for l in mine if l not in known]
    for where, what in POWER:
        if where.search(p): return [l for l in new if what.search(l)]
    return None if new else []
