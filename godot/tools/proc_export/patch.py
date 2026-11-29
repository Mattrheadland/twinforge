import re
p='/home/claude/twinforge/scratch/procx/render3d/villain-rigs.js'
s=open(p).read()
SKIP={'rig','L','e','pv','p','Math','THREE','legs','ears'}
out=[];pos=0
for m in re.finditer(r'\n  rig\.apply = \(p\) => \{\n', s):
    # body up to the closing "\n  };\n"
    end=s.index('\n  };\n', m.end())
    body=s[m.end():end]
    ids=sorted(set(re.findall(r'(?<![.\w])([A-Za-z_]\w*)\.(?:rotation|position|scale|children)\b', body))-SKIP)
    lines=['  const __nm = (o, n) => { if (o && o.isObject3D) o.name = n; };']
    lines+=[f"  __nm({i}, '{i}');" for i in ids]
    lines+=["  __nm(root, 'root'); __nm(head, 'head'); __nm(armF, 'armF'); __nm(armB, 'armB');"]
    if 'legs' in body: lines.append("  legs.forEach((L, i) => { const s = i + (L.back ? 'b' : 'f'); __nm(L.hip, 'hip' + s); __nm(L.knee, 'knee' + s); __nm(L.boot, 'boot' + s); });")
    if 'ears' in body: lines.append("  ears.forEach((e, i) => __nm(e, 'ear' + i));")
    if 'userData.elbow' in body: lines.append("  __nm(armF.userData.elbow, 'elbowF'); __nm(armB.userData.elbow, 'elbowB');")
    lines.append("  if (rig.anchors) for (const k in rig.anchors) __nm(rig.anchors[k], 'anchor_' + k);")
    out.append(s[pos:m.start()]+'\n'+'\n'.join(lines))
    pos=m.start()
    print(ids)
out.append(s[pos:])
s=''.join(out)
s+="\nexport const RAW_BUILDERS = { crookhook: buildCrookhook, jackknife: buildJackKnife, wolfgang: buildWolfgang, payne: buildPayne };\n"
open(p,'w').write(s)
