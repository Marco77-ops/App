// Die Entwürfe laden "./support.js". Diese Datei holt dafür unsere kleine eigene Laufzeit,
// die für alle Entwürfe dieselbe ist (siehe ../dc-shim.js).
(function () {
	var script = document.createElement('script');
	script.src = '../dc-shim.js';
	document.head.appendChild(script);
})();
