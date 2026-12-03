F1 25 - Vector Motion Blur Experimental v0.1
===========================================

What this is
------------
A first tentative Swofty post-processing pass for F1 25.
It tries to bind the game's named DLSS motion-vector texture and apply a
simple depth-aware vector motion blur before the HUD.

Important limitations
---------------------
1) This package is experimental and unvalidated.
2) Swofty's postfx ABI / register layout was inferred, not officially verified.
3) The key gamble is that assets.json inputs[] can bind named game resources:
      eaid://ego_package/dlss_motion_vectors.image
      eaid://ego_package/dlss_linear_depth.image
4) This package does NOT remove native sharpening yet.
5) This package does NOT expose live settings yet.
6) It is intended for offline / Swofty usage only.

Install
-------
1. Build the DXIL shader:
      scripts\build_dxil.bat

2. Install into your game:
      powershell -ExecutionPolicy Bypass -File scripts\install_vector_mb.ps1

3. Launch F1 25 through Swofty.

4. Check loader.log for lines mentioning:
   - vector-mb-experimental
   - postfx
   - missing input / unresolved input / dxil compile / ready

Expected first outcomes
-----------------------
A) Best case:
   The pass loads and image blur changes noticeably in motion.

B) Also useful:
   The pass loads, but no visible blur. That may mean the motion-vector input
   binding failed or the vectors need different scaling.

C) Failure case:
   Swofty rejects the pass or the input binding syntax. If so, the next step
   is adjusting the manifest, not discarding the approach.

Files
-----
- postfx-src\vector_mb_00.hlsl   shader source
- postfx\vector_mb_00.dxil       compiled output after running build_dxil.bat
- scripts\install_vector_mb.ps1  installs / patches assets.json and settings.json
- scripts\uninstall_vector_mb.ps1 restores / removes it
- patches\assets_postfx_entry.json   reference snippet only
- patches\settings_addon_entry.json  reference snippet only

GitHub Actions alternative
--------------------------
Upload the CONTENTS of this directory to a new private GitHub repository,
including .github/workflows/build.yml. Run Build Vector Motion Blur DXIL
from Actions. Download the compiled artifact and extract it. No local DXC
is needed. The shader binding assumptions remain unvalidated; compilation
alone does not establish runtime compatibility. Close the game and launcher
before modifying files; a launcher profile rebuild may overwrite the patch.
