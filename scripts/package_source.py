"""Create a reviewer source archive without caches, SDK paths, or build outputs."""
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

root = Path(__file__).resolve().parent.parent
roots = ['lib', 'test', 'integration_test', 'android', 'ios', 'web', 'assets',
         'scripts', 'docs', '.github', 'README.md', 'CONTRIBUTING.md',
         'CHANGELOG.md', 'pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml',
         '.gitignore', '.metadata']
skip_parts = {'.gradle', '.cxx', 'Pods', '.symlinks', 'ephemeral', 'xcuserdata',
              '__pycache__', 'build'}
skip_names = {'local.properties', 'key.properties', 'Generated.xcconfig',
              'flutter_export_environment.sh', '.DS_Store', '.last_build_id',
              'GeneratedPluginRegistrant.h', 'GeneratedPluginRegistrant.m',
              'GeneratedPluginRegistrant.java', '.flutter-plugins-dependencies'}
output = root / 'dist' / 'field-notes-review.zip'
output.parent.mkdir(exist_ok=True)
count = 0
with ZipFile(output, 'w', ZIP_DEFLATED) as archive:
    for item in roots:
        source = root / item
        files = sorted(source.rglob('*')) if source.is_dir() else [source]
        for file in files:
            relative = file.relative_to(root)
            if not file.is_file() or file.is_symlink():
                continue
            if set(relative.parts) & skip_parts or file.name in skip_names:
                continue
            if file.suffix in {'.jks', '.keystore', '.iml', '.log', '.pyc'}:
                continue
            archive.write(file, Path('field_notes') / relative)
            count += 1
print(f'Packaged {count} source files: {output}')
