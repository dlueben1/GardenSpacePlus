"""Inspect retail or compact garden files and compare serialized invariants."""
import argparse
import collections
import hashlib
import json
import struct
from pathlib import Path


def inspect(path):
    data = path.read_bytes()

    def u(i):
        return struct.unpack_from(">I", data, i)[0]

    def check(ok, reason):
        if not ok:
            raise ValueError(f"{path}: {reason}")

    h = 0x230
    check(len(data) >= h+0x118 and (u(h), u(h+4), u(h+8)) == (40, 1234, 1),
          "not a nonempty retail garden")
    v, n, third, _, nb, capacity, vb, stored = struct.unpack_from(">8I", data, h+24)
    nodes = h + 40 + u(h+60)
    values = nodes + capacity
    check(n and n % 16 == 0 and capacity >= n and v == stored and not third
          and nodes == h+0x118 and values+v <= len(data), "bad stream extents")
    seen = bytearray(n//16)
    refs = {}
    counts = collections.Counter()
    sections = collections.Counter()
    objects = collections.Counter()
    scalar = hashlib.sha256()
    topology = hashlib.sha256()
    aliases = hashlib.sha256()

    def node(ptr):
        off = ptr - nb
        check(0 <= off < n and not off % 16, "bad node pointer")
        return nodes + off

    def word(ptr):
        off = ptr - vb
        check(0 <= off <= v-4, "bad word pointer")
        return u(values + off)

    pending = [u(h+0x48)]
    while pending:
        pos = node(pending.pop())
        index = (pos-nodes)//16
        check(not seen[index], "node repeated")
        seen[index] = 1
        child, sibling, kind, key, ptr = struct.unpack_from(">IIHHI", data, pos)
        if ptr:
            check(0 <= ptr-vb < v, "bad payload pointer")
        if sibling:
            pending.append(sibling)
        if child:
            pending.append(child)
        marker = struct.pack(">HH???", kind, key, bool(child), bool(sibling), bool(ptr))
        topology.update(marker)
        if kind in (8, 17) and ptr:
            address = word(ptr)
            symbol = refs.setdefault(address, len(refs)+1) if address else 0
            counts[kind] += 1
            aliases.update(struct.pack(">HHI", kind, key, symbol))
        if kind in (1, 2) and ptr:
            scalar.update(marker)
            scalar.update(struct.pack(">I", word(ptr)))
        if kind == 0x1777 and child:
            sections[word(u(node(child)+12))] += 1
        if kind == 0x1775 and child:
            second = u(node(child)+4)
            if second and u(node(second)+8) == 0x0002a831:
                objects[word(u(node(second)+12))] += 1
    check(all(seen), "disconnected tree")
    return dict(bytes=len(data), nodes=n//16, node_bytes=n, value_bytes=v, node_capacity=capacity,
                legacy_guard_exceeded=(n >= 0x88cccc or v >= 0x4bffff),
                legacy_file_exceeded=len(data) > 0xe00600, sections=dict(sections),
                object_fields=dict(objects), pointer_fields=dict(counts), distinct_tokens=len(refs),
                topology=topology.hexdigest(), scalar_state=scalar.hexdigest(),
                reference_aliases=aliases.hexdigest(), sha256=hashlib.sha256(data).hexdigest())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("first", type=Path)
    parser.add_argument("second", nargs="?", type=Path)
    args = parser.parse_args()
    a = inspect(args.first)
    if not args.second:
        print(json.dumps(a, indent=2))
        return
    b = inspect(args.second)
    delta = {}
    for key, old in a.items():
        new = b[key]
        if isinstance(old, dict):
            changes = {k: new.get(k, 0)-old.get(k, 0) for k in sorted(old.keys() | new.keys())}
            delta[key] = {k: d for k, d in changes.items() if d}
        elif old != new:
            delta[key] = [old, new]
    print(json.dumps(dict(equal=[k for k in a if a[k] == b[k]], differences=delta), indent=2))


if __name__ == "__main__":
    main()
