(() => {
  "use strict";

  const data = window.MoodDiaryData;
  const main = document.querySelector("#main");
  const header = document.querySelector(".site-header");
  const modal = document.querySelector("#prompt");
  const notice = document.querySelector("#notice");
  const weekdays = ["월", "화", "수", "목", "금", "토", "일"];
  const routes = {
    lock: renderLock,
    home: renderHome,
    list: renderList,
    detail: renderDetail,
    editor: renderEditor,
    settings: renderSettings,
  };
  let route = { page: "lock" };
  let selection = today();
  let searchQuery = "";
  let draft = null;
  let noticeTimer;

  function element(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined) node.textContent = text;
    return node;
  }

  function button(text, className) {
    const node = element("button", className, text);
    node.type = "button";
    return node;
  }

  function dateKey(date) {
    const year = String(date.getFullYear()).padStart(4, "0");
    const month = String(date.getMonth() + 1).padStart(2, "0");
    const day = String(date.getDate()).padStart(2, "0");
    return [year, month, day].join("-");
  }

  function today() {
    return dateKey(new Date());
  }

  function localDate(year, month, day) {
    const date = new Date();
    date.setHours(12, 0, 0, 0);
    date.setFullYear(year, month - 1, day);
    return date;
  }

  function dateParts(key) {
    return key.split("-").map(Number);
  }

  function formatDate(key) {
    const [year, month, day] = dateParts(key);
    return `${year}년 ${month}월 ${day}일`;
  }

  function shortDate(date) {
    return `${date.getMonth() + 1}월 ${date.getDate()}일`;
  }

  function preview(text) {
    const trimmed = text.trim();
    return trimmed.length > 512 ? `${trimmed.slice(0, 512)}…` : trimmed;
  }

  function entryPreview(entry) {
    return preview(entry.body || entry.sections[0]?.text || entry.transcript);
  }

  function moodBadge(mood) {
    const { label, emoji } = data.moods[mood];
    const badge = element("span", "mood-pill", `${emoji} ${label}`);
    badge.dataset.mood = mood;
    return badge;
  }

  function showNotice(message) {
    window.clearTimeout(noticeTimer);
    notice.textContent = message;
    noticeTimer = window.setTimeout(() => { notice.textContent = ""; }, 3500);
  }

  function formError(form, message) {
    const error = form.querySelector(".error-message");
    error.hidden = !message;
    error.textContent = message;
  }

  function go(page, options = {}) {
    if (modal.open) modal.close();
    route = { page, ...options };
    render();
    window.scrollTo(0, 0);
    main.focus({ preventScroll: true });
  }

  function goBack(target = { page: "home" }) {
    const { page, ...options } = target;
    go(page, options);
  }

  function render() {
    const { page } = route;
    header.hidden = page === "lock";
    main.className = "page";
    if (page === "lock") main.classList.add("page-lock");
    if (page !== "home" && page !== "lock") main.classList.add("page-narrow");
    const activePage = page === "detail" ? route.back?.page : page;
    for (const item of header.querySelectorAll(".nav-button")) {
      if (item.dataset.page === activePage) item.setAttribute("aria-current", "page");
      else item.removeAttribute("aria-current");
    }
    const view = document.querySelector(`#${page}-view`);
    main.replaceChildren(view.content.cloneNode(true));
    try {
      routes[page]();
    } catch (error) {
      const card = element("section", "card empty-state");
      card.append(element("h1", "", "화면을 열 수 없어요"), element("p", "helper", error.message));
      const retry = button("다시 시도", "button button-secondary");
      retry.addEventListener("click", render);
      card.append(retry);
      main.replaceChildren(card);
    }
  }

  function renderLock() {
    const needsPin = !data.hasPin();
    const form = main.querySelector("form");
    const { pin, confirmation } = form.elements;
    const submit = form.querySelector("[type=submit]");
    main.querySelector("[data-lock-instructions]").textContent = needsPin
      ? "일기를 열 때 사용할 숫자 4자리 비밀번호를 설정하세요."
      : "숫자 4자리 비밀번호를 입력하세요.";
    if (!needsPin) form.querySelector("[data-confirm-field]").remove();
    pin.autocomplete = needsPin ? "new-password" : "current-password";
    submit.textContent = needsPin ? "비밀번호 설정" : "로그인";

    form.addEventListener("submit", async event => {
      event.preventDefault();
      formError(form, "");
      submit.disabled = true;
      try {
        if (needsPin) {
          await data.setPin(pin.value, confirmation.value);
        } else if (!await data.verifyPin(pin.value)) {
          formError(form, "비밀번호를 확인해 주세요.");
          pin.select();
          return;
        }
        selection = data.all()[0]?.date ?? today();
        go("home");
      } catch (error) {
        formError(form, error.message);
      } finally {
        submit.disabled = false;
      }
    });
  }

  function renderHome() {
    const entries = data.all();
    const byDate = new Map(entries.map(entry => [entry.date, entry]));
    const [year, month, selectedDay] = dateParts(selection);
    const first = localDate(year, month, 1);
    const offset = (first.getDay() + 6) % 7;
    const daysInMonth = localDate(year, month + 1, 0).getDate();
    const currentDate = today();
    const monthLabel = `${year}년 ${month}월`;
    main.querySelector("#calendar-month").textContent = monthLabel;
    main.querySelector(".calendar-count").textContent =
      `이번 달 기록 ${entries.filter(entry => entry.date.slice(0, 7) === selection.slice(0, 7)).length}일`;

    for (const control of main.querySelectorAll("[data-month-offset]")) {
      const direction = Number(control.dataset.monthOffset);
      control.disabled = (direction < 0 && year === 1 && month === 1)
        || (direction > 0 && year === 9999 && month === 12);
      control.addEventListener("click", () => {
        const last = localDate(year, month + direction + 1, 0);
        last.setDate(Math.min(selectedDay, last.getDate()));
        selection = dateKey(last);
        render();
        main.querySelector(`[data-month-offset="${direction}"]:enabled`)?.focus();
      });
    }

    const todayButton = main.querySelector("[data-today]");
    todayButton.addEventListener("click", () => {
      selection = today();
      render();
      main.querySelector("[data-today]").focus();
    });
    const calendarWeekdays = main.querySelector(".calendar-weekdays");
    calendarWeekdays.append(...weekdays.map(day => element("span", "", day)));

    const calendarDays = main.querySelector(".calendar-days");
    for (let index = 0; index < offset; index += 1) {
      calendarDays.append(element("span", "day-blank"));
    }
    for (let day = 1; day <= daysInMonth; day += 1) {
      const key = dateKey(localDate(year, month, day));
      const entry = byDate.get(key);
      const cell = button("", "day");
      cell.append(element("span", "day-number", day));
      cell.setAttribute("aria-pressed", String(key === selection));
      cell.setAttribute("aria-label", `${formatDate(key)}, ${entry ? data.moods[entry.mood].label : "일기 쓰기"}`);
      if (key === currentDate) cell.setAttribute("aria-current", "date");
      if (entry) {
        cell.dataset.mood = entry.mood;
        cell.append(element("span", "day-dot"));
      }
      cell.addEventListener("click", () => openDate(key));
      calendarDays.append(cell);
    }

    const legend = main.querySelector(".calendar-legend");
    for (const [mood, { label }] of Object.entries(data.moods)) {
      const item = element("span", "legend-item");
      item.dataset.mood = mood;
      item.append(element("span", "legend-dot"), document.createTextNode(label));
      legend.append(item);
    }

    const selected = localDate(year, month, selectedDay);
    const monday = selectedDay - (selected.getDay() + 6) % 7;
    main.querySelector(".week-range").textContent =
      `${shortDate(localDate(year, month, monday))} ~ ${shortDate(localDate(year, month, monday + 6))}`;
    const week = main.querySelector(".week-days");
    weekdays.forEach((day, index) => {
      const entry = byDate.get(dateKey(localDate(year, month, monday + index)));
      const mood = entry && data.moods[entry.mood];
      const item = element("li");
      const symbol = element("span", "week-symbol", mood?.emoji ?? "–");
      if (entry) symbol.dataset.mood = entry.mood;
      symbol.setAttribute("role", "img");
      symbol.setAttribute("aria-label", mood?.label ?? "기록 없음");
      item.append(symbol, element("span", "week-label", day));
      week.append(item);
    });

    const entry = byDate.get(selection);
    main.querySelector("#selected-date").textContent = formatDate(selection);
    const excerpt = main.querySelector(".selected-preview");
    if (entry) excerpt.append(moodBadge(entry.mood));
    else excerpt.textContent = "아직 기록이 없어요.";
    const selectedButton = main.querySelector(".selected-card button");
    selectedButton.textContent = entry ? "일기 열기" : "일기 쓰기";
    selectedButton.addEventListener("click", () => openDate(selection));
  }

  function openDate(date) {
    try {
      const entry = data.get(date);
      if (entry) showDetail(entry, { page: "home" });
      else openEditor(date);
    } catch (error) {
      showNotice(error.message);
    }
  }

  function renderList() {
    const search = main.querySelector("input[type=search]");
    const list = main.querySelector(".entry-list");
    const count = main.querySelector(".search-count");
    const entries = data.all();
    search.value = searchQuery;

    function refreshResults() {
      const query = search.value.trim().toLocaleLowerCase("ko");
      searchQuery = search.value;
      const matches = entries.filter(entry => !query || [
        entry.date, formatDate(entry.date), data.moods[entry.mood].label,
        entry.body, entry.transcript, ...entry.sections.map(section => section.text),
      ].some(field => field.toLocaleLowerCase("ko").includes(query)));

      count.textContent = query ? `검색 결과 ${matches.length}개` : `일기 ${matches.length}개`;
      list.replaceChildren();
      if (!matches.length) {
        const empty = element("div", "card empty-state");
        empty.append(element("p", "", query ? "검색 결과가 없어요." : "작성한 일기가 아직 없어요."));
        if (!query) {
          const write = button("일기 쓰기", "button button-primary");
          write.addEventListener("click", openToday);
          empty.append(write);
        }
        list.append(empty);
      }
      for (const entry of matches) {
        const card = button("", "card entry-card");
        const row = element("span", "entry-card-top");
        const title = element("time", "entry-date", formatDate(entry.date));
        title.dateTime = entry.date;
        row.append(title, moodBadge(entry.mood));
        card.append(row, element("span", "entry-preview", entryPreview(entry)));
        card.addEventListener("click", () => showDetail(entry, { page: "list" }));
        list.append(card);
      }
    }
    search.addEventListener("input", refreshResults);
    refreshResults();
  }

  function showDetail(entry, back = { page: "home" }) {
    selection = entry.date;
    go("detail", { date: entry.date, back });
  }

  function renderDetail() {
    const entry = data.get(route.date);
    if (!entry) {
      goBack(route.back);
      showNotice("이 날짜의 일기를 찾을 수 없어요.");
      return;
    }
    main.querySelector(".back-button").addEventListener("click", () => goBack(route.back));
    main.querySelector("h1").textContent = formatDate(entry.date);
    main.querySelector(".detail-mood").append(moodBadge(entry.mood));
    main.querySelector("[data-edit]").addEventListener("click", () => openEditor(entry.date, entry));
    const content = main.querySelector(".detail-content");
    if (entry.body) content.append(detailCard("일기 내용", entry.body));
    for (const section of entry.sections) {
      const { label, emoji } = data.sections[section.kind];
      content.append(detailCard(`${emoji} ${label}`, section.text));
    }
    if (entry.transcript) {
      const raw = element("details", "card section-card");
      raw.append(element("summary", "", "카톡 원본"), element("pre", "transcript-copy", entry.transcript));
      content.append(raw);
    }
  }

  function detailCard(title, text) {
    const card = element("section", "card section-card");
    card.append(element("h2", "", title), element("p", "entry-copy", text));
    return card;
  }

  function openToday() {
    if (draft?.dirty || draft?.importing) {
      go("editor");
      return;
    }
    const date = today();
    openEditor(date, data.get(date), true);
  }

  function openEditor(date, existing = null, suggestDate = false) {
    const back = route;
    const originalDate = existing?.date ?? null;
    if (draft && draft.startDate === date && draft.originalDate === originalDate) {
      if (back.page === "home" && !suggestDate) selection = date;
      go("editor");
      return;
    }
    function start() {
      if (back.page === "home" && !suggestDate) selection = date;
      draft = {
        startDate: date,
        originalDate,
        back,
        date,
        mood: existing?.mood ?? "good",
        body: existing?.body ?? "",
        transcript: existing?.transcript ?? "",
        originalTranscript: existing?.transcript ?? "",
        originalSections: existing?.sections ?? [],
        canSuggestDate: suggestDate && !existing,
        dirty: false,
        importing: false,
        attachmentMessage: "",
      };
      go("editor");
    }
    if (draft?.dirty || draft?.importing) {
      confirmAction("작성 중인 일기를 바꿀까요?", "지금까지 작성한 내용이 지워져요.", "다른 날짜 열기", start);
    } else {
      start();
    }
  }

  function editorSections(entry) {
    return entry.originalTranscript && entry.originalTranscript !== entry.transcript ? [] : entry.originalSections;
  }

  function renderEditor() {
    const entry = draft;
    const form = main.querySelector(".editor-form");
    const { body, date, chat } = form.elements;
    const deleting = form.querySelector("[data-delete]");
    const back = main.querySelector(".back-button");
    back.addEventListener("click", () => goBack(entry.back));
    if (entry.originalDate) main.querySelector("h1").textContent = "일기 수정";
    date.value = entry.date;
    body.value = entry.body;
    date.addEventListener("input", () => {
      entry.date = date.value;
      entry.canSuggestDate = false;
      entry.dirty = true;
      formError(form, "");
    });
    body.addEventListener("input", () => {
      entry.body = body.value;
      entry.dirty = true;
      formError(form, "");
    });

    const choices = form.querySelector(".mood-options");
    for (const [mood, { label, emoji }] of Object.entries(data.moods)) {
      const option = element("label", "mood-option");
      option.dataset.mood = mood;
      const input = element("input");
      input.type = "radio";
      input.name = "mood";
      input.value = mood;
      input.checked = entry.mood === mood;
      input.addEventListener("change", () => {
        entry.mood = mood;
        entry.dirty = true;
      });
      option.append(input, element("span", "", `${emoji} ${label}`));
      choices.append(option);
    }

    form.querySelector("[data-import]").addEventListener("click", () => chat.click());
    chat.addEventListener("change", () => {
      const [file] = chat.files;
      chat.value = "";
      if (file) importChat(file, entry);
    });
    form.querySelector("[data-preview]").addEventListener("click", () => {
      const source = element("pre", "transcript-copy", entry.transcript);
      openPrompt("카톡 원본 미리보기", source, "닫기");
    });
    form.querySelector("[data-remove-chat]").addEventListener("click", () => {
      confirmAction("첨부한 대화를 제거할까요?", "", "제거", () => {
        entry.transcript = "";
        entry.dirty = true;
        entry.attachmentMessage = "첨부를 제거했어요.";
        refreshAttachment(entry);
      }, true);
    });
    deleting.hidden = !entry.originalDate;
    deleting.addEventListener("click", () => {
      confirmAction("이 일기를 삭제할까요?", "일기와 첨부한 대화가 함께 삭제돼요.", "삭제", () => {
        try {
          data.remove(entry.originalDate);
          draft = null;
          goBack(entry.back.page === "detail" ? entry.back.back : entry.back);
          showNotice("일기를 삭제했어요.");
        } catch (error) {
          formError(form, error.message);
        }
      }, true);
    });
    form.addEventListener("submit", event => {
      event.preventDefault();
      if (entry.importing) return;
      const sections = editorSections(entry);
      const text = body.value.trim();
      if (!text && !entry.transcript && !sections.length) {
        formError(form, "일기 내용을 입력하거나 카톡 대화를 첨부해 주세요.");
        body.focus();
        return;
      }
      try {
        const saved = data.save({
          date: date.value, mood: entry.mood, body: text, sections, transcript: entry.transcript,
        }, entry.originalDate);
        draft = null;
        showDetail(saved, entry.back.page === "detail" ? entry.back.back : entry.back);
        showNotice("일기를 저장했어요.");
      } catch (error) {
        formError(form, error.message);
      }
    });
    refreshAttachment(entry);
  }

  function refreshAttachment(entry) {
    if (route.page !== "editor" || draft !== entry) return;
    const form = main.querySelector(".editor-form");
    const attached = Boolean(entry.transcript);
    const excerpt = form.querySelector(".attachment-preview");
    const status = form.querySelector("[data-import-status]");
    excerpt.hidden = !attached;
    excerpt.textContent = attached ? preview(entry.transcript) : "";
    form.querySelector("[data-file-help]").hidden = attached;
    form.querySelector("[data-preview]").hidden = !attached;
    form.querySelector("[data-remove-chat]").hidden = !attached;
    form.querySelector("[data-import]").disabled = entry.importing;
    form.querySelector("[data-remove-chat]").disabled = entry.importing;
    form.querySelector("[data-delete]").disabled = entry.importing;
    form.querySelector("[type=submit]").disabled = entry.importing;
    form.querySelector("[data-body-label]").textContent = attached || editorSections(entry).length
      ? "일기 내용 (선택)" : "일기 내용";
    status.textContent = entry.importing ? "카톡 대화를 읽고 있어요." : entry.attachmentMessage;
    status.hidden = !status.textContent;
  }

  async function importChat(file, entry) {
    entry.importing = true;
    entry.attachmentMessage = "";
    refreshAttachment(entry);
    try {
      const chat = await data.readChat(file);
      if (draft !== entry) return;
      if (entry.transcript && entry.transcript !== chat.text) {
        if (route.page !== "editor" || modal.open) {
          entry.attachmentMessage = "첨부를 바꾸려면 파일을 다시 선택해 주세요.";
          return;
        }
        confirmAction("첨부한 대화를 바꿀까요?", "", "바꾸기", () => applyChat(entry, chat));
      } else {
        applyChat(entry, chat);
      }
    } catch (error) {
      entry.attachmentMessage = error.message;
    } finally {
      entry.importing = false;
      refreshAttachment(entry);
    }
  }

  function applyChat(entry, chat) {
    const suggested = entry.canSuggestDate && chat.suggestedDate;
    try {
      if (suggested && !data.get(suggested)) {
        entry.date = suggested;
        if (route.page === "editor") main.querySelector("input[name=date]").value = suggested;
        entry.attachmentMessage = `대화 날짜인 ${formatDate(suggested)}로 설정했어요. 날짜를 바꿀 수 있어요.`;
      } else {
        entry.attachmentMessage = "카톡 대화를 첨부했어요.";
      }
      entry.canSuggestDate = false;
      entry.transcript = chat.text;
      entry.dirty = true;
    } catch (error) {
      entry.attachmentMessage = error.message;
    }
    refreshAttachment(entry);
  }

  function renderSettings() {
    const form = main.querySelector("form");
    const { current, pin, confirmation } = form.elements;
    const submit = form.querySelector("[type=submit]");
    main.querySelector(".back-button").addEventListener("click", () => goBack(route.back));
    main.querySelector("[data-lock]").addEventListener("click", () => {
      searchQuery = "";
      window.clearTimeout(noticeTimer);
      notice.textContent = "";
      go("lock");
    });
    form.addEventListener("submit", async event => {
      event.preventDefault();
      formError(form, "");
      submit.disabled = true;
      try {
        await data.changePin(current.value, pin.value, confirmation.value);
        form.reset();
        if (form.isConnected) showNotice("비밀번호를 변경했어요.");
      } catch (error) {
        formError(form, error.message);
      } finally {
        submit.disabled = false;
      }
    });
  }

  function openPrompt(title, content, label, action, danger = false) {
    const form = modal.querySelector("form");
    const heading = element("h2", "", title);
    heading.id = "prompt-title";
    form.replaceChildren(heading);
    if (content) form.append(content);
    const actions = element("div", "button-row");
    const close = button(action ? "취소" : label, "button button-secondary");
    close.addEventListener("click", () => modal.close());
    actions.append(close);
    if (action) {
      const confirm = button(label, `button ${danger ? "button-danger" : "button-primary"}`);
      confirm.addEventListener("click", () => {
        modal.close();
        action();
      });
      actions.append(confirm);
    }
    form.append(actions);
    modal.showModal();
    close.focus();
  }

  function confirmAction(title, message, label, action, danger = false) {
    const content = message ? element("p", "helper", message) : null;
    openPrompt(title, content, label, action, danger);
  }

  header.addEventListener("click", event => {
    const control = event.target.closest("button[data-page]");
    const next = control?.dataset.page;
    if (!next || next === route.page) return;
    try {
      if (next === "editor") openToday();
      else if (next === "settings") go("settings", { back: route });
      else go(next);
    } catch (error) {
      showNotice(error.message);
    }
  });

  render();
})();
