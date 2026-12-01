const statusBar = document.getElementById('statusBar');
const outputLog = document.getElementById('outputLog');
const moduleButtons = document.querySelectorAll('.modules-bar .btn');
const cleanBtn = document.getElementById('cleanBtn');
const toggleAllBtn = document.getElementById('toggleAllBtn');
const aggressiveCheck = document.getElementById('aggressiveCheck');
const checklistPanel = document.getElementById('checklistPanel');
const summaryCards = document.getElementById('summaryCards');
const spaceBeforeEl = document.getElementById('spaceBefore');
const spaceReclaimedEl = document.getElementById('spaceReclaimed');
const spaceAfterEl = document.getElementById('spaceAfter');

let selectedModule = 'all';
let parsedItems = [];

function setBusy(busy, message) {
  [...moduleButtons, cleanBtn, toggleAllBtn, aggressiveCheck].forEach((el) => {
    el.disabled = busy;
  });
  if (message) statusBar.textContent = message;
}

function parseDryRunItems(stdout) {
  const items = [];
  const lines = stdout.split('\n');
  for (const line of lines) {
    const match = line.match(/^\s*\d+\)\s+(.+)$/);
    if (!match) continue;
    const label = match[1].trim();
    const dashPath = label.match(/—\s+(\/.+)$/);
    const directPath = label.match(/^(\/\S+)/);
    if (dashPath) {
      items.push({ type: 'path', value: dashPath[1].trim(), label });
    } else if (directPath) {
      items.push({ type: 'path', value: directPath[1].trim(), label });
    } else {
      const containerName = label.split(/\s+/)[0];
      items.push({ type: 'docker-container', value: containerName, label });
    }
  }
  return items;
}

function renderChecklist(items) {
  checklistPanel.innerHTML = '';
  if (items.length === 0) {
    checklistPanel.hidden = true;
    toggleAllBtn.disabled = true;
    cleanBtn.disabled = !(selectedModule === 'docker' && aggressiveCheck.checked);
    return;
  }

  items.forEach((item, idx) => {
    const labelEl = document.createElement('label');
    labelEl.className = 'check-item';
    const cb = document.createElement('input');
    cb.type = 'checkbox';
    cb.dataset.index = String(idx);
    cb.addEventListener('change', updateCleanButtonState);
    const span = document.createElement('span');
    span.textContent = item.label;
    labelEl.appendChild(cb);
    labelEl.appendChild(span);
    checklistPanel.appendChild(labelEl);
  });

  checklistPanel.hidden = false;
  toggleAllBtn.disabled = false;
  toggleAllBtn.textContent = 'Marcar Todos';
  updateCleanButtonState();
}

function getCheckedItems() {
  const checkboxes = checklistPanel.querySelectorAll('input[type="checkbox"]:checked');
  return [...checkboxes].map((cb) => parsedItems[Number(cb.dataset.index)]);
}

function updateCleanButtonState() {
  const count = getCheckedItems().length;
  cleanBtn.disabled = count === 0 && !(selectedModule === 'docker' && aggressiveCheck.checked);
}

async function runAnalyze(mod) {
  summaryCards.hidden = true;
  checklistPanel.hidden = true;
  parsedItems = [];
  setBusy(true, `Analisando "${mod}" (dry-run)...`);
  outputLog.textContent = 'Executando análise...\n';

  try {
    const result = await window.cleanMac.analyzeModule(mod);
    outputLog.textContent = result.stdout || '(sem saída)';
    if (result.stderr) outputLog.textContent += `\n[stderr]\n${result.stderr}`;
    parsedItems = parseDryRunItems(result.stdout || '');
    setBusy(false, `Análise de "${mod}" concluída (${parsedItems.length} itens encontrados).`);
    renderChecklist(parsedItems);
  } catch (err) {
    outputLog.textContent = `Erro: ${err.message}`;
    setBusy(false, 'Erro na análise.');
  }
}

moduleButtons.forEach((btn) => {
  btn.addEventListener('click', () => {
    moduleButtons.forEach((b) => b.classList.remove('active'));
    btn.classList.add('active');
    selectedModule = btn.dataset.module;
    runAnalyze(selectedModule);
  });
});

toggleAllBtn.addEventListener('click', () => {
  const checkboxes = checklistPanel.querySelectorAll('input[type="checkbox"]');
  const allChecked = [...checkboxes].every((cb) => cb.checked);
  checkboxes.forEach((cb) => {
    cb.checked = !allChecked;
  });
  toggleAllBtn.textContent = allChecked ? 'Marcar Todos' : 'Desmarcar Todos';
  updateCleanButtonState();
});

aggressiveCheck.addEventListener('change', updateCleanButtonState);

cleanBtn.addEventListener('click', async () => {
  const chosen = getCheckedItems();
  const confirmed = window.confirm(
    `Confirmar remoção de ${chosen.length} item(ns) selecionado(s)?\nEsta ação não pode ser desfeita.`
  );
  if (!confirmed) return;

  summaryCards.hidden = true;
  setBusy(true, `Limpando ${chosen.length} item(ns)...`);
  outputLog.textContent = '';

  const removeListener = window.cleanMac.onCleanupLog((chunk) => {
    outputLog.textContent += chunk;
    outputLog.parentElement.scrollTop = outputLog.parentElement.scrollHeight;
  });

  try {
    const res = await window.cleanMac.cleanSelected({
      items: chosen,
      moduleName: selectedModule,
      aggressive: aggressiveCheck.checked,
    });
    summaryCards.hidden = false;
    spaceBeforeEl.textContent = res.before;
    spaceReclaimedEl.textContent = res.reclaimed;
    spaceAfterEl.textContent = res.after;

    // Refresh checklist without clearing summary cards or cleanup log
    statusBar.textContent = `Limpeza concluída! Espaço recuperado: ${res.reclaimed}. Atualizando lista...`;
    const refreshed = await window.cleanMac.analyzeModule(selectedModule);
    parsedItems = parseDryRunItems(refreshed.stdout || '');
    renderChecklist(parsedItems);
    setBusy(false, `Limpeza concluída! Espaço recuperado: ${res.reclaimed}. (${parsedItems.length} itens restantes)`);
  } catch (err) {
    outputLog.textContent += `\nErro: ${err.message}`;
    setBusy(false, 'Erro durante a limpeza.');
  } finally {
    removeListener();
  }
});

// Auto-run dry-run on default option ("all") on startup
runAnalyze(selectedModule);
