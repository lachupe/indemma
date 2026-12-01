# blender -b -P install_assets.py -- /abs/makehuman_system_assets_cc0.zip
import bpy, sys, addon_utils
zip_path = sys.argv[sys.argv.index("--") + 1]
print("ENABLED", [m for m in bpy.context.preferences.addons.keys() if "mpfb" in m])
print("LOAD_PACK", bpy.ops.mpfb.load_pack(filepath=zip_path))
from bl_ext.blender_org.mpfb.services.assetservice import AssetService
from bl_ext.blender_org.mpfb.services.locationservice import LocationService
AssetService.rescan_pack_metadata() if hasattr(AssetService, "rescan_pack_metadata") else None
print("PACKS", AssetService.get_pack_names())
print("USERDATA", LocationService.get_user_data())
print("PROXIES", [str(p) for p in AssetService.list_proxy_assets()])
