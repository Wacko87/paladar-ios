document.addEventListener('DOMContentLoaded', () => {
  const btn = document.getElementById('copy-btn');
  const cmd = document.getElementById('build-cmd');
  if (!btn || !cmd || !navigator.clipboard) return;

  btn.addEventListener('click', () => {
    navigator.clipboard.writeText(cmd.innerText).then(() => {
      btn.textContent = '¡Copiado!';
      window.setTimeout(() => {
        btn.textContent = 'Copiar comando';
      }, 2000);
    });
  });
});
