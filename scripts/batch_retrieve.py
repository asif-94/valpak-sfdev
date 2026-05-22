#!/usr/bin/env python3
"""
Splits package.xml into batches and runs sf project retrieve start for each.
Salesforce Metadata API has a 10,000 component limit per retrieve call.
"""

import xml.etree.ElementTree as ET
import subprocess
import sys
import os
import tempfile

PACKAGE_XML = os.path.join(os.path.dirname(__file__), '..', 'manifest', 'package.xml')
TARGET_ORG = 'valpak_sfdev'
BATCH_SIZE = 35  # types per batch; tune down if still hitting limit
API_VERSION = '66.0'

NS = 'http://soap.sforce.com/2006/04/metadata'

def parse_types(path):
    tree = ET.parse(path)
    root = tree.getroot()
    types = []
    for t in root.findall(f'{{{NS}}}types'):
        name = t.find(f'{{{NS}}}name').text
        members = [m.text for m in t.findall(f'{{{NS}}}members')]
        types.append((name, members))
    return types

def build_package_xml(types_batch, version):
    lines = ['<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
             f'<Package xmlns="{NS}">']
    for name, members in types_batch:
        lines.append('    <types>')
        for m in members:
            lines.append(f'        <members>{m}</members>')
        lines.append(f'        <name>{name}</name>')
        lines.append('    </types>')
    lines.append(f'    <version>{version}</version>')
    lines.append('</Package>')
    return '\n'.join(lines)

def run_retrieve(pkg_xml_content, batch_num, total):
    with tempfile.NamedTemporaryFile(mode='w', suffix='.xml', prefix=f'batch{batch_num}_', delete=False) as f:
        f.write(pkg_xml_content)
        tmp_path = f.name

    print(f'\n{"="*60}')
    print(f'Batch {batch_num}/{total}: running retrieve...')
    print(f'{"="*60}')

    try:
        result = subprocess.run(
            ['sf', 'project', 'retrieve', 'start',
             '--manifest', tmp_path,
             '--target-org', TARGET_ORG],
            capture_output=False,
            text=True
        )
        if result.returncode != 0:
            print(f'[WARN] Batch {batch_num} finished with exit code {result.returncode}')
        return result.returncode
    finally:
        os.unlink(tmp_path)

def main():
    all_types = parse_types(PACKAGE_XML)
    print(f'Total metadata types: {len(all_types)}')

    batches = [all_types[i:i+BATCH_SIZE] for i in range(0, len(all_types), BATCH_SIZE)]
    print(f'Splitting into {len(batches)} batches of up to {BATCH_SIZE} types each')

    errors = []
    for i, batch in enumerate(batches, 1):
        names = [n for n, _ in batch]
        print(f'\nBatch {i}: {names[0]} → {names[-1]} ({len(batch)} types)')
        pkg = build_package_xml(batch, API_VERSION)
        rc = run_retrieve(pkg, i, len(batches))
        if rc != 0:
            errors.append(i)

    print(f'\n{"="*60}')
    if errors:
        print(f'Done. Batches with errors: {errors}')
        sys.exit(1)
    else:
        print('All batches retrieved successfully.')

if __name__ == '__main__':
    main()
