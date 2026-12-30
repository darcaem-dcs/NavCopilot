(() => {
    const el = id => document.getElementById(id);
    window.AEM_UI.register({
        collect: () => ({ moduleNavCopilot: el('toggleNav').checked, navAutoCallouts: el('navAuto').checked, navHelosOnly: el('navHelos').checked }),
        apply(s) {
            el('toggleNav').checked = s.moduleNavCopilot === true;
            if (s.navAutoCallouts !== null) el('navAuto').checked = s.navAutoCallouts;
            if (s.navHelosOnly !== null) el('navHelos').checked = s.navHelosOnly;
        }
    });
})();
