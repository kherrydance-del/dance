function parseIncomingData(rawData) {
  if (!rawData) return null;
  if (typeof rawData === 'object') return rawData;
  if (typeof rawData === 'string') {
    try {
      return JSON.parse(rawData);
    } catch (_) {
      return null;
    }
  }
  return null;
}

function setItemStateById(id, enabled) {
  if (!id) return;
  Object.keys(tabCatalog).forEach((tabKey) => {
    const list = tabCatalog[tabKey] || [];
    list.forEach((entry) => {
      if (entry.id === id) {
        entry.enabled = Boolean(enabled);
      }
    });
  });
  renderRows();
}

window.addEventListener('message', (event) => {
  const data = parseIncomingData(event && event.data);
  if (!data || typeof data !== 'object') return;

  const cmd = data.action || data.type;
  if (cmd === 'toggleMenu') {
    const vis = typeof data.visible === 'boolean'
      ? data.visible
      : (typeof data.open === 'boolean' ? data.open : undefined);
    setVisible(vis);
  } else if (cmd === 'selectTab') {
    selectTab(data.tab ?? 0);
  } else if (cmd === 'nextTab' || cmd === 'arrowRight') {
    selectTab(currentTabIndex + 1);
  } else if (cmd === 'prevTab' || cmd === 'arrowLeft') {
    selectTab(currentTabIndex - 1);
  } else if (cmd === 'moveUp' || cmd === 'arrowUp') {
    moveSelection(-1);
  } else if (cmd === 'moveDown' || cmd === 'arrowDown') {
    moveSelection(1);
  } else if (cmd === 'selectItem' || cmd === 'enter') {
    toggleSelectedItem();
  } else if (cmd === 'setOption' && data.id) {
    setItemStateById(data.id, data.enabled);
  }
});