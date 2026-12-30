"""Reading a copy without ever leaving it: links are followed as the old machine would, never as this one would."""
import os
def inside(root, p, last=True):
    """-> real path of p within root. last=False: do not follow p itself if it is a link."""
    todo, done, hops = [x for x in p.split('/') if x], [], 0
    while todo:
        x = todo.pop(0)
        if x == '.': continue
        if x == '..': done = done[:-1]; continue
        at = root+'/'+'/'.join(done+[x])
        if os.path.islink(at) and (todo or last):
            hops += 1
            if hops > 40: return root+'/\0loop'.replace('\0','.')
            t = os.readlink(at); todo = [y for y in t.split('/') if y] + todo
            if t.startswith('/'): done = []
            continue
        done.append(x)
    return root+'/'+'/'.join(done)
def rd(root, p, text=True):
    try:
        b = open(inside(root, p),'rb').read(); return b.decode('utf8','replace') if text else b
    except OSError: return None
