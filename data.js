(() => {
  "use strict";

  const entriesKey = "mood-diary.web.entries.v1";
  const pinKey = "mood-diary.web.pin.v1";
  const sampleDate = "2025-07-06";
  const maxFileBytes = 2 * 1024 * 1024;
  const maxTextLength = 200_000;
  const pinIterations = 120_000;

  const moods = {
    good: { label: "좋음", emoji: "😊", foreground: "#16834f", background: "#c5ebd5" },
    neutral: { label: "평범함", emoji: "🤔", foreground: "#936607", background: "#ffedaf" },
    bad: { label: "나쁨", emoji: "😠", foreground: "#b74133", background: "#ffd4cb" },
  };

  const sections = {
    summary: { label: "요약", emoji: "📝" },
    situation: { label: "상황 설명", emoji: "📄" },
    emotion: { label: "감정 표현", emoji: "😊" },
    empathy: { label: "공감과 인정", emoji: "👏" },
    comfort: { label: "따뜻한 위로", emoji: "🤗" },
    suggestion: { label: "실용적 제안", emoji: "💡" },
  };

  const samples = [
    {
      date: sampleDate,
      mood: "good",
      sections: [
        {
          kind: "summary",
          text: "대화 참여자들은 오늘 리그 오브 레전드 게임을 하기로 했으며, 이전 게임에서의 실수에 대해 언급하며 서로의 플레이 스타일에 대해 논의하고 있다.",
        },
        {
          kind: "situation",
          text: "대화 참여자들은 오늘 리그 오브 레전드 게임을 함께 하기로 계획하고 있으며, 이전 게임에서의 실수와 플레이 스타일에 대해 농담 섞인 대화를 나누고 있습니다.",
        },
        {
          kind: "emotion",
          text: "친구들 간의 유쾌한 농담과 경쟁적인 분위기가 느껴집니다. 게임에 대한 기대감과 함께 서로의 실수에 대해 가볍게 지적하며 웃음을 주고받고 있습니다.",
        },
        {
          kind: "empathy",
          text: "게임을 함께 하며 즐거운 시간을 보내려는 모습이 보기 좋습니다. 친구들과의 농담은 게임의 재미를 더해주죠.",
        },
        {
          kind: "comfort",
          text: "게임에서의 작은 실수는 누구에게나 있을 수 있는 일이니 너무 신경 쓰지 마세요. 오늘은 더 좋은 결과가 있을 거예요!",
        },
        {
          kind: "suggestion",
          text: "게임을 시작하기 전에 팀워크를 다지는 대화를 나누거나, 각자의 역할을 명확히 정해보는 것도 승리에 도움이 될 수 있습니다.",
        },
      ],
      transcript: [
        "야 ㅋㅋ 오늘 롤 ㄱ?",
        "ㅇㅋ 근데 어제 너 또 탑 던졌잖아 ㅋㅋ",
        "아 ㅅㅂ 그건 정글이 안 와서 그런 거야",
        "니들 또 싸우냐 ㅋㅋㅋ",
        "민수는 맨날 변명임 ㅋㅋ 손이 문제야 손이",
        "입 닥쳐라 진짜 오늘 캐리한다",
        "그래그래 오늘은 좀 이기자 제발ㅋㅋ",
        "던지면 진짜 부른다 집으로",
      ].join("\n"),
    },
    { date: "2025-07-05", mood: "good", body: "좋아하는 음악을 틀고 여유 있게 아침을 보냈다." },
    { date: "2025-07-04", mood: "neutral", body: "미뤄 둔 집안일을 마치고 책을 조금 읽었다." },
    { date: "2025-07-03", mood: "bad", body: "계획대로 풀리지 않아 답답했다. 잠깐 쉬면서 내일 할 일을 정리했다." },
    {
      date: "2025-07-02", mood: "good",
      body: "오랜만에 친구와 점심을 먹었다. 별일 없는 이야기를 하다가 한참 웃었다.",
    },
    { date: "2025-07-01", mood: "neutral", body: "퇴근하고 동네를 한 바퀴 걸었다. 조용한 저녁이었다." },
  ];

  const datePatterns = [
    String.raw`([0-9]{4})년[ \t]*([0-9]{1,2})월[ \t]*([0-9]{1,2})일`,
    String.raw`([0-9]{4})\.[ \t]*([0-9]{1,2})\.[ \t]*([0-9]{1,2})\.?`,
    String.raw`([0-9]{4})-([0-9]{1,2})-([0-9]{1,2})`,
    String.raw`([0-9]{4})/([0-9]{1,2})/([0-9]{1,2})`,
  ];
  const messageTime = String.raw`(?:[ \t]*(?:오전|오후)[ \t]*(?:0?[1-9]|1[0-2])|[ \tT]+(?:[01]?[0-9]|2[0-3])):[0-5][0-9](?::[0-5][0-9](?:\.[0-9]{1,9})?)?(?:Z|[+-][0-9]{2}:?[0-9]{2})?`;
  const chatDatePatterns = datePatterns.flatMap(date => [
    new RegExp(String.raw`^[ \t]*[-─—]{3,}[ \t]*${date}(?:[ \t]*[월화수목금토일]요일)?[ \t]*[-─—]{3,}[ \t]*$`),
    new RegExp(String.raw`^[ \t]*${date}${messageTime}(?=$|[ \t,│|])`),
  ]);
  const invalidChat = "읽을 수 있는 카카오톡 텍스트(.txt) 파일을 선택해 주세요.";
  const longChat = "대화가 너무 길어요. 20만 자 이하로 나누어 가져와 주세요.";
  const pinStorageError = "비밀번호를 읽거나 저장할 수 없어요. 다시 시도해 주세요.";

  function dateKey(year, month, day) {
    return [String(year).padStart(4, "0"), String(month).padStart(2, "0"), String(day).padStart(2, "0")].join("-");
  }

  function validDate(value) {
    if (typeof value !== "string" || !/^[0-9]{4}-[0-9]{2}-[0-9]{2}$/.test(value)) return false;
    const [year, month, day] = value.split("-").map(Number);
    if (year < 1) return false;
    const date = new Date(0);
    date.setUTCFullYear(year, month - 1, day);
    return date.getUTCFullYear() === year && date.getUTCMonth() === month - 1 && date.getUTCDate() === day;
  }

  function normalizeEntry(entry) {
    if (!entry || !validDate(entry.date) || !Object.hasOwn(moods, entry.mood)) {
      throw new Error("일기 날짜와 기분을 확인해 주세요.");
    }
    const { date, mood, body = "", sections: cards = [], transcript = "" } = entry;
    if (typeof body !== "string" || typeof transcript !== "string" || !Array.isArray(cards)) {
      throw new Error("일기 내용을 확인해 주세요.");
    }
    const normalizedCards = cards.map(card => {
      if (!card || !Object.hasOwn(sections, card.kind) || typeof card.text !== "string") {
        throw new Error("일기 분석 내용을 확인해 주세요.");
      }
      return { kind: card.kind, text: card.text };
    });
    return { date, mood, body, sections: normalizedCards, transcript };
  }

  function all() {
    try {
      const stored = window.localStorage.getItem(entriesKey);
      const entries = stored === null ? samples : JSON.parse(stored);
      const normalized = entries.map(normalizeEntry);
      if (new Set(normalized.map(entry => entry.date)).size !== normalized.length) {
        throw new Error("날짜가 같은 일기가 있습니다.");
      }
      return normalized.sort((first, second) => second.date.localeCompare(first.date));
    } catch (error) {
      throw new Error("저장한 일기를 열 수 없어요. 브라우저의 저장소 설정을 확인해 주세요.", { cause: error });
    }
  }

  function get(date) {
    return all().find(entry => entry.date === date) ?? null;
  }

  function writeEntries(entries) {
    try {
      window.localStorage.setItem(entriesKey, JSON.stringify(entries));
    } catch (error) {
      throw new Error("일기 변경 내용을 저장할 수 없어요. 브라우저의 저장 공간을 확인해 주세요.", { cause: error });
    }
  }

  function save(entry, replacesDate = null) {
    const normalized = normalizeEntry(entry);
    normalized.body = normalized.body.trim();
    if (!normalized.body && !normalized.transcript.trim() && !normalized.sections.length) {
      throw new Error("일기 내용을 입력하거나 대화를 첨부해 주세요.");
    }
    const entries = all();
    if (normalized.date !== replacesDate && entries.some(item => item.date === normalized.date)) {
      throw new Error("이 날짜에는 이미 일기가 있어요. 다른 날짜를 선택해 주세요.");
    }
    const updated = entries.filter(item => item.date !== replacesDate && item.date !== normalized.date);
    updated.push(normalized);
    writeEntries(updated);
    return normalized;
  }

  function remove(date) {
    const entries = all();
    writeEntries(entries.filter(entry => entry.date !== date));
  }

  function isNonText(character) {
    const point = character.codePointAt(0);
    if (point === 0x09 || point === 0x0a) return false;
    return point < 0x20 || (point >= 0x7f && point <= 0x9f)
      || (point >= 0xd800 && point <= 0xdfff)
      || (point >= 0xfdd0 && point <= 0xfdef)
      || (point & 0xffff) >= 0xfffe;
  }

  function latestChatDate(text) {
    const tomorrow = new Date();
    tomorrow.setDate(tomorrow.getDate() + 1);
    const limit = dateKey(tomorrow.getFullYear(), tomorrow.getMonth() + 1, tomorrow.getDate());
    let latest = null;

    for (const line of text.split("\n")) {
      for (const pattern of chatDatePatterns) {
        const match = pattern.exec(line);
        if (!match) continue;
        const date = dateKey(Number(match[1]), Number(match[2]), Number(match[3]));
        if (date >= "2010-01-01" && date <= limit && (latest === null || date > latest) && validDate(date)) {
          latest = date;
        }
        break;
      }
    }
    return latest;
  }

  function parseChat(text) {
    if (typeof text !== "string") throw new Error(invalidChat);
    if (text.length > maxTextLength * 2 + 1) throw new Error(longChat);
    const normalized = text.replace(/^\uFEFF/, "").replace(/\r\n?/g, "\n");
    if (normalized.length > maxTextLength) throw new Error(longChat);
    if (normalized.startsWith("%PDF-")) throw new Error(invalidChat);
    for (const character of normalized) {
      if (isNonText(character)) throw new Error(invalidChat);
    }
    if (!normalized.trim()) throw new Error("가져올 대화 내용이 비어 있어요.");
    return { text: normalized, suggestedDate: latestChatDate(normalized) };
  }

  function decodeChat(bytes) {
    // The browser's EUC-KR decoder also handles Windows code page 949.
    const startsWith = (...prefix) => prefix.every((byte, index) => bytes[index] === byte);
    const markedEncodings = [
      { prefix: [0xef, 0xbb, 0xbf], encoding: "utf-8" },
      { prefix: [0xff, 0xfe], encoding: "utf-16le" },
      { prefix: [0xfe, 0xff], encoding: "utf-16be" },
    ];
    const marked = markedEncodings.find(({ prefix }) => startsWith(...prefix));
    for (const encoding of marked ? [marked.encoding] : ["utf-8", "euc-kr"]) {
      try {
        return new TextDecoder(encoding, { fatal: true, ignoreBOM: true }).decode(bytes);
      } catch {
        // Try the next encoding if the file has no explicit encoding marker.
      }
    }
    throw new Error(invalidChat);
  }

  async function readChat(file) {
    if (!file || (file.name && !/\.txt$/i.test(file.name))) throw new Error(invalidChat);
    if (file.size > maxFileBytes) throw new Error("파일이 너무 커요. 2MB 이하의 대화 파일을 선택해 주세요.");
    let bytes;
    try {
      bytes = new Uint8Array(await file.arrayBuffer());
    } catch (error) {
      throw new Error("대화 파일을 열 수 없어요. 파일을 다시 선택해 주세요.", { cause: error });
    }
    return parseChat(decodeChat(bytes));
  }

  function readPin() {
    try {
      const stored = window.localStorage.getItem(pinKey);
      if (stored === null) return null;
      const record = JSON.parse(stored);
      if (typeof record?.salt !== "string" || !/^[0-9a-f]{32}$/.test(record.salt)
          || typeof record.hash !== "string" || !/^[0-9a-f]{64}$/.test(record.hash)) {
        throw new Error("비밀번호 저장 형식을 확인할 수 없어요.");
      }
      return record;
    } catch (error) {
      throw new Error(pinStorageError, { cause: error });
    }
  }

  function hasPin() {
    return readPin() !== null;
  }

  function validPin(pin) {
    return typeof pin === "string" && /^[0-9]{4}$/.test(pin);
  }

  function hex(bytes) {
    return Array.from(bytes, byte => byte.toString(16).padStart(2, "0")).join("");
  }

  function pinCrypto() {
    if (!window.crypto?.subtle) {
      throw new Error("이 페이지에서 비밀번호 기능을 사용할 수 없어요. HTTPS 또는 localhost로 열어 주세요.");
    }
    return window.crypto;
  }

  async function hashPin(pin, salt) {
    const { subtle } = pinCrypto();
    try {
      const key = await subtle.importKey("raw", new TextEncoder().encode(pin), "PBKDF2", false, ["deriveBits"]);
      const hash = await subtle.deriveBits({ name: "PBKDF2", hash: "SHA-256", salt, iterations: pinIterations }, key, 256);
      return hex(new Uint8Array(hash));
    } catch (error) {
      throw new Error(pinStorageError, { cause: error });
    }
  }

  async function matchesPin(record, pin) {
    if (!record || !validPin(pin)) return false;
    const salt = Uint8Array.from(record.salt.match(/../g), pair => Number.parseInt(pair, 16));
    return (await hashPin(pin, salt)) === record.hash;
  }

  async function verifyPin(pin) {
    return matchesPin(readPin(), pin);
  }

  async function storePin(pin, confirmation, previous) {
    if (!validPin(pin)) throw new Error("숫자 4자리를 입력해 주세요.");
    if (pin !== confirmation) throw new Error("두 비밀번호가 같은지 확인해 주세요.");
    const salt = pinCrypto().getRandomValues(new Uint8Array(16));
    const hash = await hashPin(pin, salt);
    const current = readPin();
    if (current?.salt !== previous?.salt || current?.hash !== previous?.hash) {
      throw new Error("비밀번호 설정이 변경됐어요. 페이지를 다시 열어 주세요.");
    }
    try {
      window.localStorage.setItem(pinKey, JSON.stringify({ salt: hex(salt), hash }));
    } catch (error) {
      throw new Error(pinStorageError, { cause: error });
    }
  }

  function setPin(pin, confirmation) {
    return storePin(pin, confirmation, null);
  }

  async function changePin(current, pin, confirmation) {
    const previous = readPin();
    if (!(await matchesPin(previous, current))) throw new Error("현재 비밀번호를 확인해 주세요.");
    await storePin(pin, confirmation, previous);
  }

  window.MoodDiaryData = {
    sampleDate, moods, sections, all, get, save, remove, readChat, parseChat, hasPin, setPin, verifyPin, changePin,
  };
})();
