(function () {
  "use strict";

  var storageKey = "dark-side-preview-theme";
  var root = document.documentElement;

  function readTheme() {
    try {
      var value = window.localStorage.getItem(storageKey);
      return value === "light" || value === "dark" ? value : "dark";
    } catch (error) {
      return "dark";
    }
  }

  function applyTheme(theme) {
    root.dataset.theme = theme;
    try {
      window.localStorage.setItem(storageKey, theme);
    } catch (error) {
      // Theme selection still works for this page when storage is unavailable.
    }

    document.querySelectorAll(".site-theme-toggle").forEach(function (button) {
      var nextTheme = theme === "dark" ? "light" : "dark";
      var label = nextTheme === "light" ? "Switch to light mode" : "Switch to dark mode";
      button.setAttribute("aria-label", label);
      button.setAttribute("title", label);
      button.setAttribute("aria-pressed", String(theme === "light"));
      button.dataset.currentTheme = theme;
      button.innerHTML = theme === "dark"
        ? '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4"></circle><path d="M12 2v2M12 20v2M4.93 4.93l1.42 1.42M17.65 17.65l1.42 1.42M2 12h2M20 12h2M4.93 19.07l1.42-1.42M17.65 6.35l1.42-1.42"></path></svg><span>Light</span>'
        : '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20.9 13A8.5 8.5 0 0 1 11 3.1 8.5 8.5 0 1 0 20.9 13Z"></path></svg><span>Dark</span>';
    });
    document.querySelectorAll(".site-profile-theme-action").forEach(function (button) {
      button.textContent = theme === "dark" ? "Switch to light mode" : "Switch to dark mode";
    });
  }

  function makeThemeButton() {
    var button = document.createElement("button");
    button.type = "button";
    button.className = "site-theme-toggle";
    button.addEventListener("click", function () {
      applyTheme(root.dataset.theme === "dark" ? "light" : "dark");
    });
    return button;
  }

  function makeSearchDialog() {
    var dialog = document.createElement("dialog");
    dialog.className = "site-search-dialog";
    dialog.setAttribute("aria-labelledby", "site-search-title");

    var title = document.createElement("h2");
    title.id = "site-search-title";
    title.textContent = "Search the catalog";
    var description = document.createElement("p");
    description.textContent = "Choose videos or games, then enter a title or keyword.";

    var form = document.createElement("form");
    form.method = "get";
    form.action = "/design-preview";
    var queryLabel = document.createElement("label");
    queryLabel.appendChild(document.createTextNode("Search term"));
    var query = document.createElement("input");
    query.type = "search";
    query.name = "q";
    query.placeholder = "Enter a title or keyword";
    query.autocomplete = "off";
    query.required = true;
    queryLabel.appendChild(query);

    var scopeLabel = document.createElement("label");
    scopeLabel.appendChild(document.createTextNode("Search in"));
    var scope = document.createElement("select");
    scope.name = "screen";
    [["videos", "Videos"], ["games", "Games"]].forEach(function (item) {
      var option = document.createElement("option");
      option.value = item[0];
      option.textContent = item[1];
      scope.appendChild(option);
    });
    scopeLabel.appendChild(scope);

    var actions = document.createElement("div");
    actions.className = "site-search-actions";
    var cancel = document.createElement("button");
    cancel.type = "button";
    cancel.textContent = "Cancel";
    cancel.addEventListener("click", function () { dialog.close(); });
    var submit = document.createElement("button");
    submit.type = "submit";
    submit.textContent = "Search";
    actions.append(cancel, submit);
    form.append(queryLabel, scopeLabel, actions);
    dialog.append(title, description, form);
    document.body.appendChild(dialog);
    return { dialog: dialog, query: query };
  }

  function installHeaderControls() {
    var existingDialog = document.querySelector(".site-search-dialog");
    var searchDialog = existingDialog
      ? { dialog: existingDialog, query: existingDialog.querySelector('input[name="q"]') }
      : makeSearchDialog();
    document.querySelectorAll(".preview_headerRight__PWtgH").forEach(function (header) {
      if (!header.querySelector(".site-theme-toggle")) {
        var themeButton = makeThemeButton();
        var profileLink = header.querySelector("a");
        header.insertBefore(themeButton, profileLink || null);
      }

      var oldSearch = header.querySelector(".preview_search__D1v2z");
      if (oldSearch && !header.querySelector(".site-search-trigger")) {
        var trigger = document.createElement("button");
        trigger.type = "button";
        trigger.className = oldSearch.className + " site-search-trigger";
        trigger.setAttribute("aria-label", "Search videos or games");
        var icon = oldSearch.querySelector("svg");
        if (icon) trigger.appendChild(icon.cloneNode(true));
        var label = document.createElement("span");
        label.textContent = "Search videos and games";
        trigger.appendChild(label);
        trigger.addEventListener("click", function () {
          if (typeof searchDialog.dialog.showModal === "function") searchDialog.dialog.showModal();
          else searchDialog.dialog.setAttribute("open", "open");
          window.setTimeout(function () { searchDialog.query.focus(); }, 0);
        });
        oldSearch.replaceWith(trigger);
      }
    });

    applyTheme(root.dataset.theme || readTheme());
  }

  var profileTabs = {
    saved: {
      title: "Saved videos",
      description: "Keep a personal list of videos to return to later.",
      state: "Saved items are not connected in this preview.",
      detail: "Your saved list will appear here when account activity is connected."
    },
    library: {
      title: "Your library",
      description: "Quick access to saved items and account activity.",
      shortcuts: [
        ["Saved videos", "saved"],
        ["Saved games", "saved-games"],
        ["Viewed history", "history"],
        ["Download history", "downloads"]
      ]
    },
    "saved-games": {
      title: "Saved games",
      description: "Keep games you want to come back to in one place.",
      state: "Saved games are not connected in this preview.",
      detail: "Your saved games will appear here when account activity is connected."
    },
    "game-history": {
      title: "Recently viewed games",
      description: "Continue exploring games you opened recently.",
      state: "Game viewing history is not connected in this preview.",
      detail: "Recently viewed games will appear here when account activity is connected."
    },
    history: {
      title: "Viewed history",
      description: "Pick up where you left off.",
      state: "Viewing history is not connected in this preview.",
      detail: "Recently viewed items will appear here when account activity is connected."
    },
    downloads: {
      title: "Download history",
      description: "Review items you have downloaded.",
      state: "Download history is not available in this preview.",
      detail: "This preview does not store download activity."
    },
    notifications: {
      title: "Notifications",
      description: "Updates about activity on your account.",
      state: "Notifications are not connected in this preview.",
      detail: "There are no account notifications to show here yet."
    },
    settings: {
      title: "Account settings",
      description: "Profile and display preferences.",
      state: "Account editing is not connected in this preview.",
      detail: "You can still change the display theme from this page."
    }
  };

  function profileHref(tab) {
    return "/design-preview?screen=profile&tab=" + encodeURIComponent(tab);
  }

  function updateProfileLinks() {
    var menuLinks = document.querySelectorAll(".preview-extra_menuPanel__D4FKm a");
    menuLinks.forEach(function (link) {
      var label = link.textContent.trim().toLowerCase();
      if (label.indexOf("saved videos") !== -1) link.href = profileHref("saved");
      else if (label.indexOf("saved games") !== -1) link.href = profileHref("saved-games");
      else if (label.indexOf("viewed history") !== -1) link.href = profileHref("history");
      else if (label.indexOf("download history") !== -1) link.href = profileHref("downloads");
      else if (label.indexOf("notifications") !== -1) link.href = profileHref("notifications");
      else if (label.indexOf("profile & settings") !== -1) link.href = profileHref("settings");
    });

    var rows = document.querySelectorAll(".preview-extra_profileLinks__3yWam a");
    rows.forEach(function (link) {
      var label = link.textContent.trim().toLowerCase();
      if (label.indexOf("viewed history") !== -1) link.href = profileHref("history");
      else if (label.indexOf("saved videos") !== -1) link.href = profileHref("saved");
      else if (label.indexOf("saved games") !== -1) link.href = profileHref("saved-games");
      else if (label.indexOf("notifications") !== -1) link.href = profileHref("notifications");
      else if (label.indexOf("account settings") !== -1) link.href = profileHref("settings");
    });

    document.querySelectorAll(".preview_sectionTitle__AwzgM > a").forEach(function (link) {
      var title = link.parentElement && link.parentElement.querySelector("h2");
      var heading = title ? title.textContent.toLowerCase() : "";
      var isVideoHistory = heading.indexOf("recently viewed") !== -1 && heading.indexOf("games") === -1;
      link.href = isVideoHistory ? profileHref("history") : profileHref("library");
      link.setAttribute("aria-label", isVideoHistory ? "View all recently viewed videos" : "View your full library");
    });
  }

  function ensureLibraryRows() {
    var list = document.querySelector(".preview-extra_profileLinks__3yWam");
    if (!list) return;
    var labels = Array.from(list.querySelectorAll("a")).map(function (link) {
      return link.textContent.trim().toLowerCase();
    });
    var additions = [
      ["Saved games", "Games you bookmarked", "saved-games", "M12 3v18m-9-9h18"],
      ["Download history", "Your downloaded items", "downloads", "M12 3v12m0 0 5-5m-5 5-5-5M5 21h14"]
    ];
    additions.forEach(function (item) {
      if (labels.some(function (label) { return label.indexOf(item[0].toLowerCase()) !== -1; })) return;
      var link = document.createElement("a");
      link.href = profileHref(item[2]);
      link.innerHTML = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="' + item[3] + '"></path></svg><span><strong></strong><small></small></span><b aria-hidden="true">›</b>';
      link.querySelector("strong").textContent = item[0];
      link.querySelector("small").textContent = item[1];
      list.appendChild(link);
    });
  }

  function addDemoNote() {
    var identity = document.querySelector(".preview-extra_profileIdentity__i1U4N");
    if (!identity || identity.querySelector(".site-profile-demoNote")) return;
    var note = document.createElement("p");
    note.className = "site-profile-demoNote";
    note.textContent = "Preview profile · sample activity, not linked to a real account.";
    identity.appendChild(note);

    var stats = document.querySelector(".preview-extra_profileStats__TrPwL");
    if (stats) {
      var metrics = [
        ["—", "Videos viewed"], ["—", "Saved videos"], ["—", "Games viewed"],
        ["—", "Saved games"], ["—", "Downloads"], ["Sample", "Member since"]
      ];
      stats.textContent = "";
      metrics.forEach(function (metric) {
        var card = document.createElement("div");
        var value = document.createElement("strong");
        value.textContent = metric[0];
        var label = document.createElement("span");
        label.textContent = metric[1];
        card.append(value, label);
        stats.appendChild(card);
      });
    }
  }

  function addGameActivitySection() {
    var page = document.querySelector(".preview_page__QtjiK");
    if (!page || page.querySelector(".site-profile-games-history")) return;
    var heading = document.createElement("div");
    heading.className = "preview_sectionTitle__AwzgM site-profile-games-history";
    var copy = document.createElement("div");
    var title = document.createElement("h2");
    title.textContent = "Recently viewed games";
    var description = document.createElement("p");
    description.textContent = "Your game activity will be collected here.";
    copy.append(title, description);
    var viewAll = document.createElement("a");
    viewAll.href = profileHref("game-history");
    viewAll.textContent = "View all ↗";
    viewAll.setAttribute("aria-label", "View all recently viewed games");
    heading.append(copy, viewAll);
    var empty = document.createElement("div");
    empty.className = "site-profile-empty site-profile-gameEmpty";
    var state = document.createElement("strong");
    state.textContent = "No game activity in this sample profile.";
    var detail = document.createElement("p");
    detail.textContent = "Recently viewed games will appear here when account activity is connected.";
    empty.append(state, detail);
    var browse = document.createElement("a");
    browse.className = "site-profile-browseGames";
    browse.href = "/design-preview?screen=games";
    browse.textContent = "Browse games";
    empty.appendChild(browse);
    page.append(heading, empty);
  }

  function renderProfileTab(tab) {
    var data = profileTabs[tab];
    var page = document.querySelector(".preview_page__QtjiK");
    if (!data || !page) return;
    var previousPanel = page.querySelector(".site-profile-view");
    if (previousPanel) previousPanel.remove();

    document.body.classList.add("site-profile-page");
    var overview = page.querySelectorAll(
      ".preview-extra_profilePanel__d5RHM, .preview-extra_profileStats__TrPwL, .preview-extra_profileLinks__3yWam, .preview_videoGrid__MovAv, .preview_sectionTitle__AwzgM, .site-profile-gameEmpty"
    );
    overview.forEach(function (element) { element.hidden = true; });

    var panel = document.createElement("section");
    panel.className = "site-profile-view";
    panel.setAttribute("aria-labelledby", "site-profile-tab-title");
    var title = document.createElement("h2");
    title.id = "site-profile-tab-title";
    title.textContent = data.title;
    var description = document.createElement("p");
    description.textContent = data.description;
    panel.append(title, description);
    if (data.state) {
      var state = document.createElement("div");
      state.className = "site-profile-empty";
      var stateTitle = document.createElement("strong");
      stateTitle.textContent = data.state;
      var stateDetail = document.createElement("p");
      stateDetail.textContent = data.detail;
      state.append(stateTitle, stateDetail);
      panel.appendChild(state);
    }

    var actions = document.createElement("div");
    actions.className = "site-profile-viewActions";
    var back = document.createElement("a");
    back.href = "/design-preview?screen=profile";
    back.textContent = "Back to profile";
    actions.appendChild(back);
    if (data.shortcuts) {
      var shortcuts = document.createElement("div");
      shortcuts.className = "site-profile-shortcuts";
      data.shortcuts.forEach(function (shortcut) {
        var anchor = document.createElement("a");
        anchor.href = profileHref(shortcut[1]);
        anchor.textContent = shortcut[0] + " ›";
        shortcuts.appendChild(anchor);
      });
      panel.appendChild(shortcuts);
    } else if (tab === "saved" || tab === "history" || tab === "saved-games" || tab === "game-history") {
      var browse = document.createElement("a");
      browse.href = tab === "saved-games" || tab === "game-history" ? "/design-preview?screen=games" : "/design-preview?screen=videos";
      browse.className = "site-profile-primary";
      browse.textContent = tab === "saved-games" || tab === "game-history" ? "Browse games" : "Browse videos";
      actions.appendChild(browse);
    }
    if (tab === "settings") {
      var theme = document.createElement("button");
      theme.type = "button";
      theme.className = "site-profile-theme-action";
      theme.addEventListener("click", function () {
        var current = root.dataset.theme === "light" ? "light" : "dark";
        applyTheme(current === "dark" ? "light" : "dark");
      });
      theme.textContent = root.dataset.theme === "light" ? "Switch to dark mode" : "Switch to light mode";
      actions.appendChild(theme);
    }
    panel.appendChild(actions);
    page.appendChild(panel);
  }

  function init() {
    installHeaderControls();
    var isProfile = Boolean(document.querySelector(".preview-extra_profilePanel__d5RHM"));
    if (!isProfile) return;
    document.body.classList.add("site-profile-page");
    updateProfileLinks();
    ensureLibraryRows();
    addDemoNote();
    addGameActivitySection();
    var tab = new URLSearchParams(window.location.search).get("tab");
    if (tab) renderProfileTab(tab);
  }

  applyTheme(readTheme());
  function initAfterPageLoad() {
    init();
    window.setTimeout(init, 700);
  }

  if (document.readyState === "complete") initAfterPageLoad();
  else window.addEventListener("load", initAfterPageLoad, { once: true });
})();
