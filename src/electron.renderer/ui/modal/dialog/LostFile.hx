package ui.modal.dialog;

class LostFile extends ui.modal.Dialog {
	var onNewPath : String->Void;
	var onCancelCb : Null<Void->Void>;
	var resolved = false;

	public function new(lostPath:String, onNewPath:(absPath:String)->Void, ?onNewDir:(absDir:String)->Void, ?onCancel:Void->Void) {
		super("lostFile");

		App.LOG.error("Lost file: "+lostPath);

		this.onNewPath = onNewPath;
		this.onCancelCb = onCancel;

		var fp = dn.FilePath.fromFile(lostPath);
		var lostName = fp.fileName;
		var lostFileWithExt = fp.fileWithExt;
		var lostExt = fp.extension;

		addTitle( Lang.t._("File not found!"), true );
		addParagraph(Lang.t._("The following file cannot be found anymore:") );

		jContent.append( JsTools.makePath(lostPath) );

		addParagraph(Lang.t._("What do you want to do?") );
		addButton(Lang.t._("Locate the file"), "confirm", function() {
			var lostFullPath = project.makeAbsoluteFilePath( fp.full );
			var lostDir = dn.FilePath.extractDirectoryWithoutSlash(lostFullPath, true);
			var baseDir = NT.fileExists(lostDir) ? lostDir : project.getProjectDir();

			dn.js.ElectronDialogs.openFile(lostExt==null ? null : ["."+lostExt], baseDir, function(newPath:String) {
				newPath = StringTools.replace(newPath, "\\", "/");
				var newName = dn.FilePath.fromFile(newPath).fileName;
				if( newName!=lostName ) {
					// Different naming, that could be suspicious
					new Confirm(
						Lang.t._("The selected file has a different name: are you sure it's the one? Selecting a different file may have dramatic results."),
						pickNewPath.bind(newPath)
					);
				}
				else
					pickNewPath(newPath);
			});
		});

		if( onNewDir!=null ) {
			addButton(Lang.t._("Locate folder..."), "confirm", function() {
				var lostFullPath = project.makeAbsoluteFilePath( fp.full );
				var lostDir = dn.FilePath.extractDirectoryWithoutSlash(lostFullPath, true);
				var baseDir = NT.fileExists(lostDir) ? lostDir : project.getProjectDir();

				dn.js.ElectronDialogs.openDir(baseDir, function(dirPath:String) {
					var cleanDir = StringTools.replace(dirPath, "\\", "/");
					while( cleanDir.length>1 && StringTools.endsWith(cleanDir, "/") )
						cleanDir = cleanDir.substr(0, cleanDir.length-1);

					var candidatePath = cleanDir + "/" + lostFileWithExt;
					if( NT.fileExists(candidatePath) ) {
						onNewDir(cleanDir);
						pickNewPath(candidatePath);
					}
					else {
						new Warning(Lang.t._("Could not find \"::file::\" inside the selected folder:\n::dir::", {
							file: lostFileWithExt,
							dir: cleanDir,
						}));
					}
				});
			});
		}

		addButton(Lang.t._("Fix that later"), "cancel", ()->{
			App.LOG.general("Relocation canceled");
			close();
		});
	}

	override function onClose() {
		super.onClose();
		if( !resolved && onCancelCb!=null ) {
			var cb = onCancelCb;
			onCancelCb = null;
			cb();
		}
	}

	function pickNewPath(newPath:String) {
		resolved = true;
		new LastChance( Lang.t._("Relocated a lost file"), editor.project );
		App.LOG.fileOp("Relocated lost file: "+newPath);
		onNewPath(newPath);
		close();
	}
}
