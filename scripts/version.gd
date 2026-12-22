## Au lancement, demande au serveur s'il existe une version plus récente. Sans réponse (serveur endormi, pas d'internet) : rien.
class_name Version
extends HTTPRequest

signal nouvelle(numero: String)

const ADRESSE := "https://serveur.tail43c9a7.ts.net/bloomfall/"

static func actuelle() -> String: return str(ProjectSettings.get_setting("application/config/version", "0"))

## « 1.10 » est plus récent que « 1.9 ».
static func plus_recente(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for k in maxi(x.size(), y.size()):
		var p := int(x[k]) if k < x.size() else 0
		var q := int(y[k]) if k < y.size() else 0
		if p != q:
			return p > q
	return false

func demander(adresse := "") -> void:
	timeout = 6.0
	max_redirects = 0
	body_size_limit = 2000
	request_completed.connect(_reponse)
	if adresse == "":
		adresse = ADRESSE + "version.json"
		if OS.has_feature("web"):
			adresse = str(JavaScriptBridge.eval("location.origin+location.pathname.replace(/[^\\/]*$/,'')+'version.json?'+Date.now()"))
	request(adresse)

func _reponse(ok: int, code: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	if ok != RESULT_SUCCESS or code != 200:
		return
	var j := JSON.new()
	var d = j.data if j.parse(corps.get_string_from_utf8()) == OK else null
	if d is Dictionary and d.get("version") is String and d.version.length() < 16 and plus_recente(d.version, actuelle()):
		nouvelle.emit(d.version)

## Le bouton : la page se recharge, ou le navigateur télécharge l'installateur, qui met le jeu à jour.
static func aller() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("location.reload()")
	else:
		OS.shell_open(ADRESSE + ("Bloomfall-Installer.exe" if OS.has_feature("windows") else ""))
