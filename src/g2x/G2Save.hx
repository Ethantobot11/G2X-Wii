package g2x;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;

enum G2SaveStatus {
	SUCCESSFUL;
	FS_ERROR;
	USES_3DSX;
}

class G2Save {
	public var status(default, null):G2SaveStatus;
	public var data:Dynamic = {};
	private var savePath:String = "sd:/apps/DELTASHIT/Saves/save.json";

	public function new(files:Int = 16, dirs:Int = 1) {
		status = SUCCESSFUL;
		// No SD card mounted (e.g. a vWii channel launch whose mount timed
		// out): keep settings in memory only and never touch sd:.
		if (!wii.Storage.hasSd()) return;
		try {
			final dir = haxe.io.Path.directory(savePath);
			if (dir != null && dir != "") G2.ensureDir(dir);

			if (FileSystem.exists(savePath)) {
				var content = File.getContent(savePath);
				if (content != null && content.length > 0) {
					data = Json.parse(content);
				}
			}
			status = SUCCESSFUL;
		} catch (e:Dynamic) {
			trace("Error: Failed to read Save Data: " + e);
			status = FS_ERROR;
		}
	}

	public function flush():Bool {
		if (status != SUCCESSFUL || !wii.Storage.hasSd()) return false;

		try {
			File.saveContent(savePath, Json.stringify(data));
			return true;
		} catch (e:Dynamic) {
			trace("Failed to flush save: " + e);
			return false;
		}
	}

	public function delete(alsoResetData:Bool = true):Bool {
		if (status != SUCCESSFUL || !wii.Storage.hasSd()) return false;

		if (alsoResetData) data = {};

		try {
			if (FileSystem.exists(savePath)) {
				FileSystem.deleteFile(savePath);
			}
			return true;
		} catch (e:Dynamic) {
			return false;
		}
	}
}
