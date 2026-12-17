// Kleine eigene Laufzeit, damit die Entwürfe (*.dc.html) per Doppelklick im Browser laufen.
//
// Die Entwürfe stammen aus Claudes Design-Fläche und sind unverändert übernommen. Dort bringt
// die Fläche ihre eigene Laufzeit mit, die nicht ins Repo gehört. Diese Datei ersetzt sie nur
// so weit, wie unsere Entwürfe sie brauchen: {{ wert }}, <sc-if>, <sc-for>, onClick und setState.
// Kleine Unterschiede zum Original sind möglich, vor allem bei Animationen.
(function () {
	'use strict';

	var PLACEHOLDER = /\{\{([^}]*)\}\}/g;
	var WHOLE = /^\s*\{\{([^}]*)\}\}\s*$/;

	// Liest "a.b.c" aus den Werten der Komponente oder einer Schleife.
	function lookup(expr, scope) {
		expr = expr.trim();
		if (expr === 'true') return true;
		if (expr === 'false') return false;
		var value = scope;
		expr.split('.').forEach(function (key) {
			value = value == null ? undefined : value[key];
		});
		return value;
	}

	function fill(text, scope) {
		return text.replace(PLACEHOLDER, function (_, expr) {
			var value = lookup(expr, scope);
			return value == null ? '' : String(value);
		});
	}

	function inner(text) {
		var whole = WHOLE.exec(text || '');
		return whole ? whole[1] : (text || '');
	}

	function buildChildren(node, scope, out) {
		for (var child = node.firstChild; child; child = child.nextSibling) build(child, scope, out);
	}

	// Baut aus einem Knoten der Vorlage echte Knoten mit eingesetzten Werten.
	function build(node, scope, out) {
		if (node.nodeType === 3) {
			out.appendChild(document.createTextNode(fill(node.nodeValue, scope)));
			return;
		}
		if (node.nodeType !== 1) return;
		var tag = node.localName;
		if (tag === 'sc-if') {
			if (lookup(inner(node.getAttribute('value')), scope)) buildChildren(node, scope, out);
			return;
		}
		if (tag === 'sc-for') {
			var list = lookup(inner(node.getAttribute('list')), scope) || [];
			var name = node.getAttribute('as') || 'item';
			list.forEach(function (item) {
				var loopScope = Object.create(scope);
				loopScope[name] = item;
				buildChildren(node, loopScope, out);
			});
			return;
		}
		var el = document.createElementNS(node.namespaceURI, tag);
		for (var i = 0; i < node.attributes.length; i++) {
			var attr = node.attributes[i];
			var whole = WHOLE.exec(attr.value);
			var value = whole ? lookup(whole[1], scope) : fill(attr.value, scope);
			if (attr.name.toLowerCase() === 'onclick' && whole) {
				el.__click = value;
			} else if (attr.name.indexOf('aria-') === 0) {
				el.setAttribute(attr.name, String(value));
			} else if (value === true) {
				el.setAttribute(attr.name, '');
			} else if (value !== false && value != null) {
				el.setAttribute(attr.name, value);
			}
		}
		buildChildren(node, scope, el);
		out.appendChild(el);
	}

	function syncAttributes(from, to) {
		var i;
		for (i = from.attributes.length - 1; i >= 0; i--) {
			if (!to.hasAttribute(from.attributes[i].name)) from.removeAttribute(from.attributes[i].name);
		}
		for (i = 0; i < to.attributes.length; i++) {
			var attr = to.attributes[i];
			if (from.getAttribute(attr.name) !== attr.value) from.setAttribute(attr.name, attr.value);
		}
	}

	// Gleicht die Seite an den neuen Stand an, statt alles neu zu bauen. Sonst würde jede
	// laufende Animation bei jeder Änderung von vorn beginnen.
	function morph(from, to) {
		var a = from.firstChild;
		var b = to.firstChild;
		while (b) {
			var nextB = b.nextSibling;
			if (!a) {
				from.appendChild(b);
			} else if (a.nodeType !== b.nodeType || a.nodeName !== b.nodeName) {
				var nextA = a.nextSibling;
				from.replaceChild(b, a);
				a = nextA;
			} else {
				if (a.nodeType === 3) {
					if (a.nodeValue !== b.nodeValue) a.nodeValue = b.nodeValue;
				} else {
					syncAttributes(a, b);
					a.__click = b.__click;
					morph(a, b);
				}
				a = a.nextSibling;
			}
			b = nextB;
		}
		while (a) {
			var gone = a;
			a = a.nextSibling;
			from.removeChild(gone);
		}
	}

	// Basisklasse, von der die Skripte in den Entwürfen erben.
	function DCLogic() {}
	DCLogic.prototype.setState = function (patch, done) {
		if (typeof patch === 'function') patch = patch(this.state);
		this.state = Object.assign({}, this.state, patch);
		this.__render();
		if (typeof done === 'function') done();
	};

	function start() {
		var root = document.querySelector('x-dc');
		if (!root) return;
		var helmet = root.querySelector('helmet');
		if (helmet) {
			while (helmet.firstChild) document.head.appendChild(helmet.firstChild);
			helmet.remove();
		}
		var template = document.createElement('template');
		template.innerHTML = root.innerHTML;
		root.textContent = '';
		root.style.display = 'block';

		var source = document.querySelector('script[data-dc-script]');
		var Component = source
			? new Function('DCLogic', source.textContent + '\nreturn Component;')(DCLogic)
			: DCLogic;
		var logic = new Component();
		logic.state = logic.state || {};
		logic.__render = function () {
			var values = typeof logic.renderVals === 'function' ? logic.renderVals() : {};
			var next = document.createDocumentFragment();
			buildChildren(template.content, values, next);
			morph(root, next);
		};
		root.addEventListener('click', function (event) {
			for (var el = event.target; el && el !== root; el = el.parentNode) {
				if (typeof el.__click === 'function') {
					if (!el.disabled) el.__click(event);
					return;
				}
			}
		});
		logic.__render();
		if (typeof logic.componentDidMount === 'function') logic.componentDidMount();
	}

	if (document.readyState === 'loading') {
		document.addEventListener('DOMContentLoaded', start);
	} else {
		start();
	}
})();
