function installPicker() {
  'use strict';
  if (!/^(https?|file|about|blob):$/.test(window.location.protocol)) return;

  // Older WebViews support file inputs but do not expose showPicker.
  var inputPrototype = HTMLInputElement.prototype;
  if (typeof inputPrototype.showPicker !== 'function') {
    Object.defineProperty(inputPrototype, 'showPicker', {
      configurable: true,
      writable: true,
      value: function () {
        if (this.type === 'file' && !this.disabled) this.click();
      }
    });
  }


  // Preserve the activation from a real tap on a label for a CSS-hidden file field.
  window.addEventListener('click', function (event) {
    var target = event.target;
    if (!event.isTrusted || event.defaultPrevented || !target || !target.closest
        || target.closest('a,button,input,select,textarea')) return;
    var label = target.closest('label[for]');
    if (!label) return;
    var input = document.getElementById(label.htmlFor);
    if (!input || input.type !== 'file' || input.disabled
        || window.getComputedStyle(input).display !== 'none') return;
    event.preventDefault();
    input.click();
  });

  if (location.protocol !== 'about:' && typeof window.showOpenFilePicker === 'function') return;
  var cancelPrevious;

  function fileHandle(file) {
    var handle = {
      kind: 'file',
      name: file.name,
      getFile: function () { return Promise.resolve(file); },
      isSameEntry: function (other) { return Promise.resolve(other === handle); },
      queryPermission: function (descriptor) {
        return Promise.resolve(descriptor && descriptor.mode === 'readwrite' ? 'denied' : 'granted');
      }
    };
    handle.requestPermission = handle.queryPermission;
    return handle;
  }

  function acceptTypes(options) {
    var extensions = [];
    (options.types || []).forEach(function (type) {
      Object.keys(type.accept || {}).forEach(function (mime) {
        // Use the requested extensions when available, as they may be narrower than the MIME type.
        var suffixes = type.accept[mime];
        extensions = extensions.concat(suffixes && suffixes.length ? suffixes : [mime]);
      });
    });
    return extensions.join(',');
  }

  Object.defineProperty(window, 'showOpenFilePicker', {
    configurable: true,
    writable: true,
    value: function (options) {
      options = options || {};
      return new Promise(function (resolve, reject) {
        if (cancelPrevious) cancelPrevious();
        var input = document.createElement('input');
        input.type = 'file';
        input.multiple = !!options.multiple;
        input.accept = acceptTypes(options);
        input.style.cssText = 'position:fixed;left:-10000px;top:0;width:1px;height:1px';
        input.tabIndex = -1;
        (document.body || document.documentElement).appendChild(input);

        function abort() { finish([]); }
        function finish(handles) {
          if (!input.parentNode) return;
          cancelPrevious = null;
          window.removeEventListener('htmlvisor-picker-cancel', abort);
          input.parentNode.removeChild(input);
          if (handles.length) resolve(handles);
          else reject(new DOMException('No se seleccionó ningún archivo.', 'AbortError'));
        }
        cancelPrevious = abort;
        window.addEventListener('htmlvisor-picker-cancel', abort);
        input.addEventListener('change', function () {
          finish(Array.prototype.map.call(input.files, fileHandle));
        });
        input.addEventListener('cancel', abort);
        // Call synchronously to preserve the site's user activation.
        input.click();
      });
    }
  });
}
installPicker();
