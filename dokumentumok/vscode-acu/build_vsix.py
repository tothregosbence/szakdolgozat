"""Package this folder into acu-asm-<version>.vsix (no Node/vsce needed).

Install:  code --install-extension acu-asm-0.1.0.vsix
then run "Developer: Reload Window" in VS Code.
"""
import json
import pathlib
import zipfile

HERE = pathlib.Path(__file__).resolve().parent
FILES = ['package.json', 'language-configuration.json', 'syntaxes/acu.tmLanguage.json']

pkg = json.loads((HERE / 'package.json').read_text(encoding='utf-8'))
for f in FILES[1:]:
    json.loads((HERE / f).read_text(encoding='utf-8'))  # fail early on broken JSON

manifest = f'''<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011" xmlns:d="http://schemas.microsoft.com/developer/vsx-schema-design/2011">
  <Metadata>
    <Identity Language="en-US" Id="{pkg['name']}" Version="{pkg['version']}" Publisher="{pkg['publisher']}" />
    <DisplayName>{pkg['displayName']}</DisplayName>
    <Description xml:space="preserve">{pkg['description']}</Description>
    <Categories>Programming Languages</Categories>
    <Properties>
      <Property Id="Microsoft.VisualStudio.Code.Engine" Value="{pkg['engines']['vscode']}" />
    </Properties>
  </Metadata>
  <Installation>
    <InstallationTarget Id="Microsoft.VisualStudio.Code" />
  </Installation>
  <Dependencies />
  <Assets>
    <Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true" />
  </Assets>
</PackageManifest>
'''

content_types = '''<?xml version="1.0" encoding="utf-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension=".json" ContentType="application/json" />
  <Default Extension=".vsixmanifest" ContentType="text/xml" />
</Types>
'''

out = HERE / f"{pkg['name']}-{pkg['version']}.vsix"
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('[Content_Types].xml', content_types)
    z.writestr('extension.vsixmanifest', manifest)
    for f in FILES:
        z.write(HERE / f, 'extension/' + f)
print(out)
