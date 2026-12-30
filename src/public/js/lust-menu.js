(() => {
  const menus = document.querySelectorAll('.preview-extra_moreMenu__AaH9A');

  for (const menu of menus) {
    const trigger = menu.querySelector('summary');
    if (!trigger) continue;

    const syncState = () => {
      trigger.setAttribute('aria-expanded', String(menu.open));
      trigger.setAttribute('aria-label', menu.open ? 'Close navigation menu' : 'Open navigation menu');
    };

    syncState();
    menu.addEventListener('toggle', syncState);

    document.addEventListener('click', (event) => {
      if (!menu.open) return;
      const panel = menu.querySelector('.preview-extra_menuPanel__D4FKm');
      const inside = (element) => {
        if (!element) return false;
        const bounds = element.getBoundingClientRect();
        return event.clientX >= bounds.left && event.clientX <= bounds.right &&
          event.clientY >= bounds.top && event.clientY <= bounds.bottom;
      };

      if (menu.contains(event.target) && (inside(panel) || inside(trigger))) return;
      menu.open = false;
    });

    document.addEventListener('keydown', (event) => {
      if (event.key !== 'Escape' || !menu.open) return;
      menu.open = false;
      trigger.focus();
    });
  }
})();
