// assets/toast.js
(function(){
  var css = '.toast-wrap{position:fixed;top:16px;left:50%;transform:translateX(-50%);z-index:99999;display:flex;flex-direction:column;gap:8px;pointer-events:none}'
    + '.toast{background:#111;color:#fff;padding:12px 18px;border-radius:10px;font-size:.9rem;font-weight:600;box-shadow:0 6px 20px rgba(0,0,0,.25);opacity:0;transform:translateY(-10px);transition:.25s;pointer-events:auto;max-width:90vw}'
    + '.toast.show{opacity:1;transform:translateY(0)}'
    + '.toast.ok{background:#10b981}.toast.err{background:#ef4444}.toast.info{background:#3b82f6}.toast.warn{background:#f59e0b}';
  var s = document.createElement('style'); s.textContent = css; document.head.appendChild(s);
  var wrap = document.createElement('div'); wrap.className = 'toast-wrap';
  document.addEventListener('DOMContentLoaded', function(){ document.body.appendChild(wrap); });
  function show(msg, type, ms){
    type = type || 'info'; ms = ms || 3000;
    var el = document.createElement('div');
    el.className = 'toast ' + type; el.textContent = msg;
    wrap.appendChild(el);
    requestAnimationFrame(function(){ el.classList.add('show'); });
    setTimeout(function(){ el.classList.remove('show'); setTimeout(function(){ el.remove(); }, 300); }, ms);
  }
  window.Toast = {
    ok: function(m,ms){ show(m,'ok',ms); },
    err: function(m,ms){ show(m,'err',ms); },
    info: function(m,ms){ show(m,'info',ms); },
    warn: function(m,ms){ show(m,'warn',ms); },
    confirm: function(msg){ return Promise.resolve(confirm(msg)); }
  };
})();