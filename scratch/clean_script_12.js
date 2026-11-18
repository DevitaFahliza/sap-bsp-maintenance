
(function () {
  var G_COLORS = {
    breakdown: {
      bg: "#fef2f2",
      text: "#dc2626",
      border: "#fecaca",
      bar: "#ef4444",
    },
    setup: {
      bg: "#fffbeb",
      text: "#d97706",
      border: "#fde68a",
      bar: "#f59e0b",
    },
    material: {
      bg: "#eff6ff",
      text: "#2563eb",
      border: "#bfdbfe",
      bar: "#3b82f6",
    },
    quality: {
      bg: "#faf5ff",
      text: "#7c3aed",
      border: "#e9d5ff",
      bar: "#8b5cf6",
    },
    operator: {
      bg: "#ecfeff",
      text: "#0891b2",
      border: "#a5f3fc",
      bar: "#06b6d4",
    },
    utility: {
      bg: "#fff7ed",
      text: "#ea580c",
      border: "#ffedd5",
      bar: "#f97316",
    },
    planned: {
      bg: "#f0fdf4",
      text: "#16a34a",
      border: "#bbf7d0",
      bar: "#10b981",
    },
    other: {
      bg: "#f8fafc",
      text: "#475569",
      border: "#e2e8f0",
      bar: "#64748b",
    },
  };

  var GROUPS = [
    {
      id: "breakdown",
      label: "Machine Breakdown",
      reasons: [
        "Spindle / Motor",
        "Servo / Axis Alarm",
        "Controller CNC Error",
        "Vacuum Pump / Meja",
        "Dust Extraction",
        "Pneumatic / Angin",
        "Electrical",
        "Tool Changer (ATC)",
      ],
    },
    {
      id: "setup",
      label: "Setup & Tooling",
      reasons: [
        "Replace Blade / Bit",
        "CNC Program Setup",
        "Replace Jig / Fixture",
        "Calibration / Zeroing",
      ],
    },
    {
      id: "material",
      label: "Awaiting Material",
      reasons: [
        "Wood / MDF Material Out",
        "Awaiting Logistics Supply",
        "Defective / NG Material",
      ],
    },
    {
      id: "quality",
      label: "Quality / Rework",
      reasons: [
        "Cutting Dimension Reject",
        "Component Rework",
        "Field QC Inspection",
      ],
    },
    {
      id: "operator",
      label: "Operator / Manpower",
      reasons: [
        "Operator Absent",
        "Break / Shift Handover",
        "Briefing / Meeting",
        "Work Training",
      ],
    },
    {
      id: "utility",
      label: "Factory Utilities",
      reasons: [
        "PLN / Genset Power Out",
        "Air Compressor Drop",
        "Chiller / Cooler Overheat",
      ],
    },
    {
      id: "planned",
      label: "Perawatan Scheduled",
      reasons: [
        "Daily PM Inspection",
        "Machine Cleaning / 5S",
        "Product Trial / Sampling",
      ],
    },
    {
      id: "other",
      label: "Others (Misc)",
      reasons: [
        "Awaiting Supervisor Instruction",
        "Other Technical Issues",
      ],
    },
  ];

  var GMAP = {};
  GROUPS.forEach(function (g) {
    GMAP[g.id] = g;
  });

  var TYPES = [
    "CNC Nesting Router",
    "CNC P2P Boring",
    "CNC Router 3-Axis",
    "CNC Router 5-Axis",
    "CNC Beam Saw",
    "CNC Edge Bander",
    "CNC Drilling",
    "CNC Tenoner",
    "CNC Moulder",
    "CNC Sanding",
    "CNC Engraving",
    "CNC Wood Lathe",
  ];

  var TECHS = [
    {
      name: "Budi Santoso",
      pm: 98,
      resp: 11,
      data: 97,
      safety: 100,
    },
    {
      name: "Cahyo Wijaya",
      pm: 92,
      resp: 16,
      data: 93,
      safety: 100,
    },
    {
      name: "Dedi Kurnia",
      pm: 85,
      resp: 26,
      data: 88,
      safety: 100,
    },
    {
      name: "Eko Prasetyo",
      pm: 95,
      resp: 14,
      data: 95,
      safety: 100,
    },
    {
      name: "Fajar Nugroho",
      pm: 90,
      resp: 19,
      data: 91,
      safety: 100,
    },
    {
      name: "Gilang Ramadhan",
      pm: 80,
      resp: 31,
      data: 82,
      safety: 95,
    },
  ];

  var K1_OFFICIALS = [
    "Annas Ardiansyah",
    "Mochammad Irfan Firdaus",
    "Sulianto",
    "Moch. Fuad Firmansyah",
    "Rudy Hadi Purnomo",
    "Sadio",
    "Moh. Roji",
    "Buky Ade Firmansyah",
    "Rudi Antoni",
  ];

  var K2_OFFICIALS = [
    "Annas Ardiansyah",
    "Mochammad Irfan Firdaus",
    "Slamet Riduwan",
    "Muhammad Nasyeh Aditya",
    "Eko Haryo Budi Prasetyo",
    "Ajudan Laksamana Yustiarno Putra",
    "Samsuri",
    "Fernanda Syafyuda Novarian Pradana",
    "Muhammad Syahrul Masgianto",
    "Thaufiq Dwi Cahyono",
    "Jainul Arifin",
  ];

  function matchK2Tech(key, list) {
    if (!list || !list.length) return null;
    var k = key.toUpperCase();
    for (var i = 0; i < list.length; i++) {
      var n = (list[i].name || "").toUpperCase();
      if (
        (k.indexOf("ANNAS") !== -1 && (n.indexOf("ANNAS") !== -1 || n.indexOf("ANAS") !== -1)) ||
        (k.indexOf("IRFAN") !== -1 && n.indexOf("IRFAN") !== -1) ||
        (k.indexOf("SLAMET") !== -1 && n.indexOf("SLAMET") !== -1) ||
        (k.indexOf("NASYEH") !== -1 && n.indexOf("NASYEH") !== -1) ||
        (k.indexOf("EKO") !== -1 && n.indexOf("EKO") !== -1) ||
        ((k.indexOf("JUDAN") !== -1 || k.indexOf("AJUDAN") !== -1) && (n.indexOf("JUDAN") !== -1 || n.indexOf("AJUDAN") !== -1)) ||
        (k.indexOf("SAMSURI") !== -1 && n.indexOf("SAMSURI") !== -1) ||
        ((k.indexOf("NANDA") !== -1 || k.indexOf("FERNANDA") !== -1) && (n.indexOf("NANDA") !== -1 || n.indexOf("FERNANDA") !== -1)) ||
        (k.indexOf("SYAHRUL") !== -1 && n.indexOf("SYAHRUL") !== -1) ||
        ((k.indexOf("TOPIK") !== -1 || k.indexOf("THAUFIQ") !== -1) && (n.indexOf("TOPIK") !== -1 || n.indexOf("THAUFIQ") !== -1)) ||
        ((k.indexOf("JAINUL") !== -1 || k.indexOf("ZAINUL") !== -1) && (n.indexOf("JAINUL") !== -1 || n.indexOf("ZAINUL") !== -1))
      ) {
        return list[i];
      }
    }
    return null;
  }

  function matchK1Tech(key, list) {
    if (!list || !list.length) return null;
    var k = key.toUpperCase();
    for (var i = 0; i < list.length; i++) {
      var n = (list[i].name || "").toUpperCase();
      if (
        (k.indexOf("ANNAS") !== -1 &&
         (n.indexOf("ANNAS") !== -1 || n.indexOf("ANAS") !== -1)) ||
        (k.indexOf("IRFAN") !== -1 && n.indexOf("IRFAN") !== -1) ||
        (k.indexOf("SULI") !== -1 &&
         (n.indexOf("SULI") !== -1 || n.indexOf("SULIANTO") !== -1)) ||
        (k.indexOf("FUAD") !== -1 && n.indexOf("FUAD") !== -1) ||
        (k.indexOf("RUDY") !== -1 && n.indexOf("RUDY") !== -1) ||
        (k.indexOf("SADIO") !== -1 && n.indexOf("SADIO") !== -1) ||
        (k.indexOf("ROJI") !== -1 && n.indexOf("ROJI") !== -1) ||
        (k.indexOf("BUKY") !== -1 && n.indexOf("BUKY") !== -1) ||
        (k.indexOf("ANTONI") !== -1 && n.indexOf("ANTONI") !== -1)
      ) {
        return list[i];
      }
    }
    return null;
  }

  if (!window.activePlant || window.activePlant === "") {
    window.activePlant = '2000';
  }
  var isCurrentKmi1 = window.activePlant === "1000";
  var isCurrentKmi2 = window.activePlant === "2000";

  if (isCurrentKmi1) {
    var rawList =
      window.cncRealData && window.cncRealData.techs
        ? window.cncRealData.techs
        : [];
    TECHS = K1_OFFICIALS.map(function (offName, idx) {
      var found = matchK1Tech(offName, rawList);
      var sCwo = found ? found.cwo || 0 : 0;
      var sMnt = found ? found.mnt || 0 : 0;
      var sMttr = found ? (typeof found.mttr !== 'undefined' ? found.mttr : 0) : 0;
      var sResp = found ? (typeof found.resp !== 'undefined' ? found.resp : 10) : 10;
      var sPm = found ? (typeof found.pm !== 'undefined' ? found.pm : 100) : 100;
      var sRepeat = found ? (typeof found.repeat !== 'undefined' ? found.repeat : 0) : 0;
      var sData = found ? (typeof found.data !== 'undefined' ? found.data : 100) : 100;
      var sSafety = found ? (typeof found.safety !== 'undefined' ? found.safety : 100) : 100;
      var sAv = found ? (typeof found.av !== 'undefined' ? found.av : 98.5) : 98.5;
      var sMtbf = found ? (typeof found.mtbf !== 'undefined' ? found.mtbf : 350) : 350;
      return {
        nik: found ? found.nik || ("K1_" + (idx + 1)) : "K1_" + (idx + 1),
        name: offName,
        pm: sPm,
        resp: sResp,
        data: sData,
        safety: sSafety,
        mttr: sMttr,
        repeat: sRepeat,
        av: sAv,
        mtbf: sMtbf,
        cwo: sCwo,
        mnt: sMnt,
      };
    });
  } else if (isCurrentKmi2) {
    var rawList2 =
      window.cncRealData && window.cncRealData.techs
        ? window.cncRealData.techs
        : [];
    TECHS = K2_OFFICIALS.map(function (offName, idx) {
      var found = matchK2Tech(offName, rawList2);
      var sCwo = found ? found.cwo || 0 : 0;
      var sMnt = found ? found.mnt || 0 : 0;
      var sMttr = found ? (typeof found.mttr !== 'undefined' ? found.mttr : 0) : 0;
      var sResp = found ? (typeof found.resp !== 'undefined' ? found.resp : 10) : 10;
      var sPm = found ? (typeof found.pm !== 'undefined' ? found.pm : 100) : 100;
      var sRepeat = found ? (typeof found.repeat !== 'undefined' ? found.repeat : 0) : 0;
      var sData = found ? (typeof found.data !== 'undefined' ? found.data : 100) : 100;
      var sSafety = found ? (typeof found.safety !== 'undefined' ? found.safety : 100) : 100;
      var sAv = found ? (typeof found.av !== 'undefined' ? found.av : 98.5) : 98.5;
      var sMtbf = found ? (typeof found.mtbf !== 'undefined' ? found.mtbf : 350) : 350;
      var sRes = found ? (typeof found.res !== 'undefined' ? found.res : 100) : 100;
      var sWoTot = found ? found.wo_tot || 0 : 0;
      return {
        nik: found ? found.nik || ("K2_" + (idx + 1)) : "K2_" + (idx + 1),
        name: offName,
        pm: sPm,
        resp: sResp,
        data: sData,
        safety: sSafety,
        mttr: sMttr,
        repeat: sRepeat,
        av: sAv,
        mtbf: sMtbf,
        cwo: sCwo,
        res: sRes,
        wo_tot: sWoTot,
        mnt: sMnt,
      };
    });
  } else if (
    window.cncRealData &&
    window.cncRealData.techs &&
    window.cncRealData.techs.length > 0
  ) {
    TECHS = window.cncRealData.techs.map(function (t, idx) {
      var sCwo = t.cwo || 0;
      var sMnt = t.mnt || 0;
      var sMttr = typeof t.mttr !== 'undefined' ? t.mttr : 0;
      var sResp = typeof t.resp !== 'undefined' ? t.resp : 10;
      var sPm = typeof t.pm !== 'undefined' ? t.pm : 100;
      var sRepeat = typeof t.repeat !== 'undefined' ? t.repeat : 0;
      var sData = typeof t.data !== 'undefined' ? t.data : 100;
      var sSafety = typeof t.safety !== 'undefined' ? t.safety : 100;
      var sAv = typeof t.av !== 'undefined' ? t.av : 98.5;
      var sMtbf = typeof t.mtbf !== 'undefined' ? t.mtbf : 350;
      var sRes = typeof t.res !== 'undefined' ? t.res : 100;
      var sWoTot = t.wo_tot || 0;
      return {
        nik: t.nik,
        name: t.name,
        pm: sPm,
        resp: sResp,
        data: sData,
        safety: sSafety,
        mttr: sMttr,
        repeat: sRepeat,
        av: sAv,
        mtbf: sMtbf,
        cwo: sCwo,
        res: sRes,
        wo_tot: sWoTot,
        mnt: sMnt,
      };
    });
  }

  var KPIS = [
    {
      k: "Availability Mesin",
      key: "av",
      w: 20,
      tgt: 95,
      floor: 70,
      hi: true,
      u: "%",
    },
    {
      k: "PM Compliance",
      key: "pm",
      w: 20,
      tgt: 90,
      floor: 0,
      hi: true,
      u: "%",
    },
    {
      k: "Ketuntasan WO",
      key: "res",
      w: 15,
      tgt: 95,
      floor: 70,
      hi: true,
      u: "%",
    },
    {
      k: "MTTR (Rata Durasi)",
      key: "mttr",
      w: 15,
      tgt: 60,
      floor: 360,
      hi: false,
      u: "m",
    },
    {
      k: "Response Time (Z001)",
      key: "resp",
      w: 10,
      tgt: 15,
      floor: 120,
      hi: false,
      u: "m",
    },
    {
      k: "Repeat Failure",
      key: "repeat",
      w: 10,
      tgt: 3,
      floor: 20,
      hi: false,
      u: "%",
    },
    {
      k: "Disiplin Log Data",
      key: "data",
      w: 10,
      tgt: 95,
      floor: 50,
      hi: true,
      u: "%",
    },
  ];

  var STORAGE_KEY = "pwid_cnc_suite_v4";
  var FREQ_T = 4;
  var DUR_T = 240;
  var SHIFT_MINUTES = 26 * 16 * 60;
  var state = null;
  var curTab = "live";
  var curFilter = "all";
  var curQuery = "";
  var curMonthFilter = "all";
  var activeTechIdx = 0;
  var lastOp = "Andi";

  function now() {
    return Date.now();
  }

  function mulberry32(a) {
    return function () {
      a |= 0;
      a = (a + 0x6d2b79f5) | 0;
      var t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  function seedData() {
    var rnd = mulberry32(20260907);
    var ri = function (min, max) {
      return Math.floor(rnd() * (max - min + 1)) + min;
    };
    var pick = function (arr) {
      return arr[ri(0, arr.length - 1)];
    };
    var ops = [
      "Andi",
      "Budi",
      "Cahyo",
      "Dedi",
      "Eko",
      "Fajar",
      "Gilang",
      "Hadi",
      "Irfan",
      "Joko",
    ];

    var machines = [];
    for (var i = 0; i < 48; i++) {
      var num = String(i + 1).padStart(2, "0");
      machines.push({
        id: i,
        code: "CNC-" + num,
        name: TYPES[i % TYPES.length] + " " + num,
        floc: "2100-CNC-" + num,
        owner: Math.floor(i / 8),
        status: "run",
        cur: null,
      });
    }

    var stops = [];
    var wpool = [
      "breakdown",
      "breakdown",
      "setup",
      "material",
      "quality",
      "operator",
      "utility",
      "planned",
      "other",
    ];
    for (var s = 0; s < 75; s++) {
      var g = GMAP[pick(wpool)];
      stops.push({
        wc: ri(0, 47),
        grp: g.id,
        reason: pick(g.reasons),
        operator: pick(ops),
        start: now() - ri(30, 40000) * 60000,
        dur: ri(10, 180) * 60000,
        resp: g.id === "breakdown" ? ri(5, 30) : null,
      });
    }

    var openStopped = [3, 13, 17, 20, 33, 40];
    openStopped.forEach(function (idx) {
      var g = GMAP[pick(wpool)];
      var since = now() - ri(15, 120) * 60000;
      var rs = null;
      if (g.id === "breakdown" && rnd() < 0.6) {
        rs = since + ri(5, 20) * 60000;
      }
      machines[idx].status = "stop";
      machines[idx].cur = {
        grp: g.id,
        reason: pick(g.reasons),
        operator: pick(ops),
        since: since,
        repairStart: rs,
        notif:
          g.id === "breakdown"
            ? String(ri(10004500, 10004999))
            : null,
      };
    });

    return { machines: machines, stops: stops };
  }

  function loadData() {
    if (
      window.cncRealData &&
      window.cncRealData.machines &&
      window.cncRealData.machines.length > 0
    ) {
      var machs = window.cncRealData.machines;
      var tLen =
        TECHS && TECHS.length > 0 ? TECHS.length : 1;
      var isKmi1 = !window.activePlant || window.activePlant === "" || window.activePlant === "1000";
      var isKmi2 = window.activePlant === "2000";
      function getKmi2Pic(floc, sec, id) {
        var str = ((floc || "") + " " + (sec || "")).toUpperCase();
        if (str.indexOf("METAL") !== -1) {
          return id % 2 === 0 ? "Anas" : "Irfan";
        }
        if (str.indexOf("CHAIR") !== -1) {
          return id % 2 === 0 ? "Slamet" : "Nasyeh";
        }
        if (str.indexOf("PAINT") !== -1 || str.indexOf("FINISH") !== -1 ||
            str.indexOf("PACK") !== -1 || str.indexOf("CARTON") !== -1) {
          return id % 2 === 0 ? "Eko" : "Judan";
        }
        if (str.indexOf("OFFICE") !== -1 || str.indexOf("UTIL") !== -1 ||
            str.indexOf("BUILDING") !== -1) {
          return "Jainul";
        }
        var m4 = id % 4;
        return m4 === 0 ? "Samsuri" : m4 === 1 ? "Nanda" : m4 === 2 ? "Syahrul" : "Topik";
      }
      function getKmi1Pic(floc, sec, id) {
        var str = (
          (floc || "") +
          " " +
          (sec || "")
        ).toUpperCase();
        if (str.indexOf("METAL") !== -1) {
          return id % 2 === 0 ? "Anas" : "Irfan";
        }
        if (str.indexOf("PANEL") !== -1) {
          return id % 2 === 0 ? "Rudy" : "Sadio";
        }
        if (
          str.indexOf("SAWMILL") !== -1 ||
          str.indexOf("SLICER") !== -1
        ) {
          return id % 2 === 0 ? "Roji" : "Buky";
        }
        if (
          str.indexOf("OFFICE") !== -1 ||
          str.indexOf("UTIL") !== -1
        ) {
          var m3 = id % 3;
          return m3 === 0
            ? "Roji"
            : m3 === 1
              ? "Buky"
              : "Rudi Antoni";
        }
        return id % 2 === 0 ? "Suli" : "Fuad";
      }

      var histTech = {};
      if (
        window.cncRealData.stops &&
        window.cncRealData.stops.length > 0
      ) {
        window.cncRealData.stops.forEach(function (s) {
          if (
            s.operator &&
            s.operator !== "Technician Regu" &&
            s.wc !== undefined
          ) {
            histTech[s.wc] = s.operator;
          }
        });
      }
      machs.forEach(function (m, idx) {
        if (isKmi1) {
          m.assignedTech = getKmi1Pic(m.floc, m.sec, m.id);
          if (
            m.cur &&
            (!m.cur.operator ||
              m.cur.operator === "Technician Regu")
          ) {
            m.cur.operator = m.assignedTech;
          }
        } else if (isKmi2) {
          m.assignedTech = getKmi2Pic(m.floc, m.sec, m.id);
          if (
            m.cur &&
            (!m.cur.operator ||
              m.cur.operator === "Technician Regu")
          ) {
            m.cur.operator = m.assignedTech;
          }
        } else {
          if (
            typeof m.owner !== "number" ||
            isNaN(m.owner)
          ) {
            var assignedIdx = -1;
            if (histTech[m.id]) {
              for (var ti = 0; ti < TECHS.length; ti++) {
                if (TECHS[ti].name === histTech[m.id]) {
                  assignedIdx = ti;
                  break;
                }
              }
            }
            m.owner =
              assignedIdx >= 0
                ? assignedIdx
                : idx % tLen;
          }
        }
        if (m.cur) {
          if (m.cur.date && m.cur.date.length === 8) {
            var yr = parseInt(
              m.cur.date.substring(0, 4),
              10
            );
            var mo =
              parseInt(m.cur.date.substring(4, 6), 10) -
              1;
            var da = parseInt(
              m.cur.date.substring(6, 8),
              10
            );
            var hr = 8;
            var mi = 0;
            var sc = 0;
            if (m.cur.time && m.cur.time.length >= 4) {
              hr = parseInt(
                m.cur.time.substring(0, 2),
                10
              );
              mi = parseInt(
                m.cur.time.substring(2, 4),
                10
              );
              if (m.cur.time.length >= 6) {
                sc = parseInt(
                  m.cur.time.substring(4, 6),
                  10
                );
              }
            }
            var dObj = new Date(yr, mo, da, hr, mi, sc);
            if (!isNaN(dObj.getTime())) {
              m.cur.since = dObj.getTime();
            }
          }
          if (
            typeof m.cur.since !== "number" ||
            isNaN(m.cur.since)
          ) {
            var offsetMin = 35 + ((idx * 17) % 180);
            m.cur.since = now() - offsetMin * 60 * 1000;
          }
        }
      });
      var stps =
        window.cncRealData.stops &&
        window.cncRealData.stops.length > 0
          ? window.cncRealData.stops
          : [];
      stps.forEach(function (s) {
        if (
          typeof s.dur === "number" &&
          s.dur > 0 &&
          s.dur < 1000
        ) {
          s.dur = s.dur * 60000;
        }
      });
      return {
        machines: machs,
        stops: stps,
      };
    }
    try {
      var raw = localStorage.getItem(STORAGE_KEY);
      if (raw) {
        var parsed = JSON.parse(raw);
        if (parsed && parsed.machines) return parsed;
      }
    } catch (e) {}
    return seedData();
  }

  function saveData() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch (e) {}
  }

  function fmtDur(ms) {
    if (typeof ms !== "number" || isNaN(ms) || ms < 0)
      return "00:00";
    var sec = Math.max(0, Math.floor(ms / 1000));
    var h = Math.floor(sec / 3600);
    var m = Math.floor((sec % 3600) / 60);
    var s = sec % 60;
    if (h > 0) {
      return (
        h +
        ":" +
        String(m).padStart(2, "0") +
        ":" +
        String(s).padStart(2, "0")
      );
    }
    return (
      String(m).padStart(2, "0") +
      ":" +
      String(s).padStart(2, "0")
    );
  }

  function fmtHM(ms) {
    if (typeof ms !== "number" || isNaN(ms) || ms < 0)
      return "00:00";
    var min = Math.max(0, Math.floor(ms / 60000));
    var h = Math.floor(min / 60);
    var m = min % 60;
    return (
      String(h).padStart(2, "0") +
      ":" +
      String(m).padStart(2, "0")
    );
  }

  function fmtDT(ms) {
    if (typeof ms !== "number" || isNaN(ms) || ms < 0)
      return "0m";
    var m = Math.round(ms / 60000);
    if (m < 60) return m + "m";
    var h = Math.floor(m / 60);
    var rem = m % 60;
    return rem ? h + "j " + rem + "m" : h + "j";
  }

  function aggData() {
    var per = state.machines.map(function (m) {
      return {
        m: m,
        allDown: 0,
        bdDown: 0,
        bdCount: 0,
        allStops: 0,
        cause: {},
        causeCnt: {},
      };
    });

    var grpTot = {};
    GROUPS.forEach(function (g) {
      grpTot[g.id] = 0;
    });
    var causeTot = {};

    function addStop(wc, grp, reason, dur) {
      if (!per[wc]) return;
      var w = per[wc];
      w.allDown += dur;
      w.allStops++;
      if (grpTot[grp] !== undefined) grpTot[grp] += dur;
      if (grp === "breakdown") {
        w.bdDown += dur;
        w.bdCount++;
        w.cause[reason] = (w.cause[reason] || 0) + dur;
        w.causeCnt[reason] = (w.causeCnt[reason] || 0) + 1;
        causeTot[reason] = (causeTot[reason] || 0) + dur;
      }
    }

    state.stops.forEach(function (s) {
      addStop(s.wc, s.grp, s.reason, s.dur);
    });
    state.machines.forEach(function (m) {
      if (m.cur)
        addStop(
          m.id,
          m.cur.grp,
          m.cur.reason,
          now() - m.cur.since,
        );
    });

    per.forEach(function (w) {
      w.av = Math.max(
        0,
        ((SHIFT_MINUTES - w.allDown / 60000) / SHIFT_MINUTES) *
          100,
      );
      w.mttr = w.bdCount ? w.bdDown / w.bdCount / 60000 : 0;
      w.mtbf = w.bdCount
        ? (SHIFT_MINUTES - w.bdDown / 60000) / 60 / w.bdCount
        : SHIFT_MINUTES / 60;
      if (w.bdCount === 0) w.grp = "stabil";
      else if (w.bdCount >= FREQ_T && w.bdDown / 60000 >= DUR_T)
        w.grp = "kronis";
      else if (w.bdCount >= FREQ_T) w.grp = "sering";
      else if (w.bdDown / 60000 >= DUR_T) w.grp = "lama";
      else w.grp = "stabil";
    });

    var totalDown = 0;
    Object.keys(grpTot).forEach(function (k) {
      totalDown += grpTot[k];
    });

    return {
      per: per,
      grpTot: grpTot,
      causeTot: causeTot,
      totalDown: totalDown,
    };
  }

  function renderClock() {
    var d = new Date();
    var clk = document.getElementById("cnc_clock");
    var dte = document.getElementById("cnc_date");
    if (clk) {
      clk.textContent =
        String(d.getHours()).padStart(2, "0") +
        "." +
        String(d.getMinutes()).padStart(2, "0") +
        "." +
        String(d.getSeconds()).padStart(2, "0");
    }
    if (dte) {
      var days = [
        "Min",
        "Sen",
        "Sel",
        "Rab",
        "Kam",
        "Jum",
        "Sab",
      ];
      var months = [
        "Jan",
        "Feb",
        "Mar",
        "Apr",
        "Mei",
        "Jun",
        "Jul",
        "Agu",
        "Sep",
        "Okt",
        "Nov",
        "Des",
      ];
      dte.textContent =
        days[d.getDay()] +
        ", " +
        d.getDate() +
        " " +
        months[d.getMonth()];
    }
  }

  function getMachineMonthInfo(x) {
    if (!x || !x.cur) {
      return {
        key: "no_date",
        year: 0,
        month: 0,
        monthName: "Tidak Ada Tanggal",
        label: "Tidak Ada Tanggal",
        sortKey: 0,
        isCurrent: false
      };
    }

    var dStr = String(x.cur.date || "").trim();
    var prDateStr = String(x.cur.pr_d || "").trim();
    var yr = 0, mo = 0;

    if (dStr && dStr.length >= 6) {
      yr = parseInt(dStr.substring(0, 4), 10);
      mo = parseInt(dStr.substring(4, 6), 10);
    } else if (prDateStr && prDateStr.indexOf(".") !== -1) {
      var parts = prDateStr.split(".");
      if (parts.length === 3) {
        mo = parseInt(parts[1], 10);
        yr = parseInt(parts[2], 10);
      }
    } else if (typeof x.cur.since === "number" && !isNaN(x.cur.since) && x.cur.since > 0) {
      var dt = new Date(x.cur.since);
      if (!isNaN(dt.getTime())) {
        yr = dt.getFullYear();
        mo = dt.getMonth() + 1;
      }
    }

    if (!yr || !mo || isNaN(yr) || isNaN(mo) || mo < 1 || mo > 12) {
      return {
        key: "other",
        year: 0,
        month: 0,
        monthName: "Lainnya",
        label: "Lainnya",
        sortKey: 0,
        isCurrent: false
      };
    }

    var months = [
      "Januari", "Februari", "Maret", "April", "Mei", "Juni",
      "Juli", "Agustus", "September", "Oktober", "November", "Desember"
    ];
    var mName = months[mo - 1] || ("Bulan " + mo);
    var sortKey = yr * 100 + mo;
    var key = yr + "-" + String(mo).padStart(2, "0");

    var nowD = new Date();
    var curYr = nowD.getFullYear();
    var curMo = nowD.getMonth() + 1;
    var isCurrent = (yr === curYr && mo === curMo);

    var label = mName + " " + yr;
    if (isCurrent) {
      label += " (Bulan Berjalan / Hari Berjalan)";
    }

    return {
      key: key,
      year: yr,
      month: mo,
      monthName: mName,
      label: label,
      sortKey: sortKey,
      isCurrent: isCurrent
    };
  }

  function getMachineCategory(x) {
    if (!x.cur) return "run";
    var st = (x.cur.state || "").toUpperCase();
    var grp = (x.cur.grp || "").toLowerCase();
    var ot = (x.cur.orderType || x.cur.auart || "").toUpperCase();
    var rsn = (x.cur.reason || "").toUpperCase();

    // 1. Menunggu TECO Check (Pekerjaan Fisik Selesai, Menunggu TECO SAP)
    // WAJIB dicek SEBELUM check TECO/COMPLETED agar tidak tertukar karena kata WAIT_TECO mengandung kata TECO!
    var isWaitTeco =
      st === "WAIT_TECO" ||
      st === "MENUNGGU_TECO" ||
      st.indexOf("WAIT_TECO") !== -1 ||
      st.indexOf("MENUNGGU_TECO") !== -1 ||
      (" " + st + " ").indexOf(" CNF ") !== -1 ||
      st.indexOf("CONFIRM") !== -1 ||
      st.indexOf("SELESAI") !== -1 ||
      st.indexOf("AJUKAN") !== -1;

    if (isWaitTeco) {
      return "wait_teco";
    }

    // 2. Selesai Penuh (Sudah TECO di SAP atau Completed) -> Mesin Kembali Beroperasi Normal
    var isDoneTeco =
      st === "COMPLETED" ||
      st === "CLOSED" ||
      st === "CLSD" ||
      st === "DONE" ||
      st.indexOf("COMPLETED") !== -1 ||
      st.indexOf("CLOSED") !== -1 ||
      st.indexOf("CLSD") !== -1 ||
      (st.indexOf("TECO") !== -1 && st.indexOf("WAIT") === -1 && st.indexOf("MENUNGGU") === -1);

    if (isDoneTeco || x.status === "run") return "run";

    // 3. On Hold Check (Menunggu Spare Part / PR / Purchasing)
    // Hanya jika pekerjaan BELUM selesai (bukan CNF/WAIT_TECO) dan memiliki PR aktif atau status HOLD / MSPT
    var hasPr = !!(
      x.cur.pr &&
      String(x.cur.pr).trim() !== "" &&
      String(x.cur.pr).trim() !== "0"
    );
    var isHold =
      !isDoneTeco &&
      (st === "HOLD" ||
       st === "HOLD_RUN" ||
       st === "HOLD_STOP" ||
       st.indexOf("HOLD") !== -1 ||
       st.indexOf("MSPT") !== -1 ||
       hasPr);

    if (isHold) {
      if (st === "HOLD_RUN" || st.indexOf("RUN") !== -1 || (x.cur.reason || "").indexOf("HOLD-RUN") !== -1) {
        return "hold_run";
      }
      return "hold_stop";
    }

    // 3. Preventive Maintenance Check (PM Terencana / Z002 yang sedang current shift)
    // PENTING: Jika auart / orderType adalah Z001 (Breakdown) atau grp === "breakdown", PASTI Breakdown (bukan PM)!
    // Jangan pernah cek substring "PM " karena akan salah mencocokkan kata seperti "RPM INVERTER"!
    var isPrev = false;
    if (ot === "Z002" || grp === "planned" || grp === "pm") {
      isPrev = true;
    } else if (ot === "Z001" || grp === "breakdown") {
      isPrev = false;
    } else if (x.cur.isPreventive) {
      isPrev = true;
    } else if (!ot && !grp) {
      isPrev = /\b(PREV|PREVENTIVE|PEMELIHARAAN RUTIN)\b/i.test(rsn);
    }

    if (isPrev) {
      return "preventive";
    }

    // 4. In Progress vs Belum di-start (RELEASED) Check
    var inRepair = !!(
      x.cur.repairStart ||
      st === "PROGRESS" ||
      st.indexOf("PROGRESS") !== -1 ||
      st.indexOf("PCNF") !== -1 ||
      st.indexOf("PROG") !== -1
    );

    if (inRepair) {
      return "progress";
    }

    // 5. Belum di-start oleh teknisi di lapangan (Status WO di SAP: RELEASED)
    return "released";
  }

  function updateHeaderStats() {
    if (!state || !state.machines) return;
    var A = aggData();
    var runCount = 0;
    var holdCount = 0;
    var holdRunCount = 0;
    var holdStopCount = 0;
    var progressCount = 0;
    var releasedCount = 0;
    var prevCount = 0;
    var tecoCount = 0;

    state.machines.forEach(function (x) {
      var cat = getMachineCategory(x);
      if (cat === "run") {
        runCount++;
      } else if (cat === "hold_run") {
        holdCount++;
        holdRunCount++;
      } else if (cat === "hold_stop") {
        holdCount++;
        holdStopCount++;
      } else if (cat === "hold") {
        holdCount++;
        holdStopCount++;
      } else if (cat === "wait_teco") {
        tecoCount++;
      } else if (cat === "preventive") {
        prevCount++;
      } else if (cat === "progress") {
        progressCount++;
      } else if (cat === "released") {
        releasedCount++;
      }
    });
    var stopCount = state.machines.length - runCount;

    var elRun = document.getElementById("stat_run");
    var elStop = document.getElementById("stat_stop");
    var elStopSub = document.getElementById("stat_stop_sub");
    var elDt = document.getElementById("stat_dt");
    var elTop = document.getElementById("stat_top_cause");
    var elTopSub = document.getElementById("stat_top_cause_sub");

    if (elRun) elRun.textContent = runCount;
    if (elStop) elStop.textContent = stopCount;
    if (elStopSub)
      elStopSub.textContent =
        stopCount +
        " machines stopped (" +
        (progressCount + releasedCount) +
        " breakdown, " +
        holdCount +
        " on hold, " +
        tecoCount +
        " ready)";
    if (elDt) elDt.textContent = fmtHM(A.totalDown);

    var subProg = document.getElementById("stat_sub_progress");
    var subProgDesc = document.getElementById("stat_sub_progress_desc");
    var subPrev = document.getElementById("stat_sub_prev");
    var subHold = document.getElementById("stat_sub_hold");
    var subTeco = document.getElementById("stat_sub_teco");
    if (subProg) subProg.textContent = progressCount + releasedCount;
    if (subProgDesc) {
      if (releasedCount > 0 && progressCount > 0) {
        subProgDesc.innerHTML = '<i class="fas fa-clock text-[8px]"></i> ' + releasedCount + ' not started, ' + progressCount + ' running';
      } else if (releasedCount > 0) {
        subProgDesc.innerHTML = '<i class="fas fa-clock text-[8px]"></i> ' + releasedCount + ' not started';
      } else {
        subProgDesc.innerHTML = '<i class="fas fa-wrench text-[8px]"></i> ' + progressCount + ' under repair';
      }
    }
    if (subPrev) subPrev.textContent = prevCount;
    if (subHold) subHold.textContent = holdCount;
    var subHoldDesc = document.getElementById("stat_sub_hold_desc");
    if (subHoldDesc) {
      if (holdRunCount > 0 && holdStopCount > 0) {
        subHoldDesc.innerHTML = '<span class="text-emerald-700 font-bold">' +
          '<i class="fas fa-play-circle text-[8px]"></i> ' + holdRunCount + ' jalan</span>, ' +
          '<span class="text-rose-700 font-bold"><i class="fas fa-power-off text-[8px]"></i> ' +
          holdStopCount + ' mati</span>';
      } else if (holdRunCount > 0) {
        subHoldDesc.innerHTML = '<span class="text-emerald-700 font-bold"><i class="fas fa-play-circle text-[8px]"></i> ' + holdRunCount + ' mesin jalan</span>';
      } else if (holdStopCount > 0) {
        subHoldDesc.innerHTML = '<span class="text-rose-700 font-bold"><i class="fas fa-power-off text-[8px]"></i> ' + holdStopCount + ' mesin mati</span>';
      } else {
        subHoldDesc.innerHTML = '<i class="fas fa-pause-circle text-[8px]"></i> Waiting Part / PO';
      }
    }
    if (subTeco) subTeco.textContent = tecoCount;

    var cAll = document.getElementById("cnt_all");
    var cRun = document.getElementById("cnt_run");
    var cStop = document.getElementById("cnt_stop");
    var cProg = document.getElementById("cnt_progress");
    var cPrev = document.getElementById("cnt_prev");
    var cHold = document.getElementById("cnt_hold");
    var cTeco = document.getElementById("cnt_wait_teco");
    if (cAll) cAll.textContent = state.machines.length;
    if (cRun) cRun.textContent = runCount;
    if (cStop) cStop.textContent = stopCount;
    if (cProg) cProg.textContent = progressCount + releasedCount;
    if (cPrev) cPrev.textContent = prevCount;
    if (cHold) cHold.textContent = holdCount;
    if (cTeco) cTeco.textContent = tecoCount;

    var topG = null,
      topV = -1;
    GROUPS.forEach(function (g) {
      if ((A.grpTot[g.id] || 0) > topV) {
        topV = A.grpTot[g.id];
        topG = g;
      }
    });
    if (elTop)
      elTop.textContent = topG && topV > 0 ? topG.label : "-";
    if (elTopSub)
      elTopSub.textContent =
        topV > 0 ? fmtHM(topV) + " total downtime" : "none";
  }

  function renderSingleMachineCard(x) {
    var oIdx =
      typeof x.owner === "number" && !isNaN(x.owner)
        ? x.owner
        : x.id % (TECHS.length || 1);
    var tech = TECHS[oIdx % TECHS.length] || TECHS[0];
    var techName =
      x.assignedTech ||
      (tech && tech.name ? tech.name : "Regu Mekanik");

    var cat = getMachineCategory(x);

    if (cat === "run") {
      x.status = "run";
    }

    if (x.status === "stop" && cat !== "run") {
      var grpInfo = GMAP[x.cur.grp] || GMAP.other;
      var isBd = x.cur.grp === "breakdown";
      var isPrev = cat === "preventive";
      var isHoldRun = cat === "hold_run";
      var isHoldStop = cat === "hold_stop" || cat === "hold";
      var isHold = isHoldRun || isHoldStop;
      var isWaitTeco = cat === "wait_teco";
      var isReleased = cat === "released";
      var inRepair = (cat === "progress" || isPrev) && (x.cur.repairStart || (x.cur.state || "").toUpperCase() === "PROGRESS");

      var borderCls = isWaitTeco
        ? "border-blue-300 hover:border-blue-500"
        : isHoldRun
          ? "border-emerald-300 hover:border-emerald-500 shadow-sm"
          : isHoldStop
            ? "border-rose-300 hover:border-rose-500 shadow-sm"
            : isPrev
              ? "border-indigo-300 hover:border-indigo-500"
              : isReleased
                ? "border-amber-300 hover:border-amber-500"
                : "border-rose-300 hover:border-rose-500";

      var topBarBg = isWaitTeco
        ? "bg-blue-500"
        : isHoldRun
          ? "bg-emerald-500"
          : isHoldStop
            ? "bg-rose-500"
            : isPrev
              ? "bg-indigo-500"
              : isReleased
                ? "bg-amber-500"
                : "bg-rose-500";

      var badgeLabel = "";
      var badgeCls = "";
      var dotCls = "";

      if (isWaitTeco) {
        badgeLabel = "PENDING TECO";
        badgeCls = "bg-blue-50 text-blue-700 border-blue-200";
        dotCls =
          '<i class="fas fa-check-circle text-blue-600 text-[9px]"></i> ';
      } else if (isHoldRun) {
        badgeLabel = "ON HOLD (MESIN JALAN)";
        badgeCls = "bg-emerald-50 text-emerald-800 border border-emerald-300";
        dotCls =
          '<i class="fas fa-play-circle text-emerald-600 text-[10px]"></i> ';
      } else if (isHoldStop) {
        badgeLabel = "ON HOLD (MESIN MATI)";
        badgeCls = "bg-rose-50 text-rose-800 border border-rose-300";
        dotCls =
          '<i class="fas fa-power-off text-rose-600 text-[10px]"></i> ';
      } else if (isPrev) {
        badgeLabel = "PREVENTIVE";
        badgeCls = "bg-indigo-50 text-indigo-700 border-indigo-200";
        dotCls =
          '<i class="fas fa-calendar-check text-indigo-600 text-[9px]"></i> ';
      } else if (isReleased) {
        badgeLabel = "NOT STARTED";
        badgeCls = "bg-amber-50 text-amber-800 border-amber-300";
        dotCls =
          '<i class="fas fa-clock text-amber-600 text-[9px]"></i> ';
      } else {
        badgeLabel = isBd ? "IN PROGRESS" : "STOP";
        badgeCls = "bg-rose-50 text-rose-700 border-rose-200";
        dotCls =
          '<span class="w-1.5 h-1.5 rounded-full bg-rose-500 animate-ping"></span> ';
      }

      var repairBadge = "";
      if (isWaitTeco) {
        repairBadge =
          '<span class="font-bold text-blue-600 truncate max-w-[145px]"><i class="fas fa-check-double text-blue-500"></i> Ready / Pending TECO</span>';
      } else if (isHoldRun) {
        repairBadge =
          '<span class="font-bold text-emerald-700 truncate max-w-[145px]"><i class="fas fa-play-circle text-emerald-600"></i> Mesin Jalan (Tunggu Part)</span>';
      } else if (isHoldStop) {
        repairBadge =
          '<span class="font-bold text-rose-700 truncate max-w-[145px]"><i class="fas fa-pause-circle text-rose-600"></i> Mesin Mati (Downtime)</span>';
      } else if (inRepair) {
        repairBadge =
          '<span class="font-bold text-emerald-600 truncate max-w-[145px]"><i class="fas fa-wrench"></i> Under Repair</span>';
      } else if (isPrev) {
        repairBadge =
          '<span class="font-bold text-indigo-600 truncate max-w-[145px]"><i class="fas fa-calendar-check"></i> Routine Maintenance</span>';
      } else if (isReleased) {
        repairBadge =
          '<span class="font-bold text-amber-700 truncate max-w-[145px]"><i class="fas fa-user-clock"></i> Not Yet Started</span>';
      } else {
        repairBadge =
          '<span class="font-bold text-rose-600 truncate max-w-[145px]"><i class="fas fa-tools"></i> Awaiting Technician</span>';
      }

      var holdPill = "";
      var tglPr =
        x.cur.pr_d ||
        (x.cur.date
          ? x.cur.date.substr(6, 2) +
            "." +
            x.cur.date.substr(4, 2) +
            "." +
            x.cur.date.substr(0, 4)
          : "");

      if (isWaitTeco) {
        var prBadgeWait = x.cur.pr ? "PR #" + x.cur.pr + " (Ready)" : "PO/TECO";
        holdPill =
          '    <div class="mt-2 py-1 px-2 rounded bg-blue-50/90 border border-blue-200 text-[10px] text-blue-900 flex items-center justify-between">';
        holdPill +=
          '      <span class="font-bold flex items-center gap-1.5 text-blue-700"><i class="fas fa-circle-check text-blue-600"></i> Machine Running (Physically Done)</span>';
        holdPill +=
          '      <span class="font-mono text-[9px] text-blue-600 font-bold bg-white px-1 py-0.5 rounded border border-blue-100">' +
          prBadgeWait +
          "</span>";
        holdPill += "    </div>";
      } else if (isHold) {
        var prNote = x.cur.pr ? " (PR #" + x.cur.pr + ")" : "";
        holdPill =
          '    <div class="mt-2 py-0.5 px-2 rounded bg-amber-50 border border-amber-200 text-[10px] text-amber-800 flex items-center justify-between">';
        holdPill +=
          '      <span class="font-bold flex items-center gap-1"><i class="fas fa-pause-circle text-amber-600"></i> ON HOLD' +
          prNote +
          "</span>";
        if (tglPr) {
          holdPill +=
            '      <span class="font-mono text-[9px] text-amber-700 font-semibold">since ' +
            tglPr +
            "</span>";
        }
        holdPill += "    </div>";
      } else if (isReleased) {
        holdPill =
          '    <div class="mt-2 py-0.5 px-2 rounded bg-amber-50/80 border border-amber-200 text-[10px] text-amber-900 flex items-center justify-between">' +
          '      <span class="font-bold flex items-center gap-1 text-amber-800"><i class="fas fa-clipboard-check text-amber-600"></i> WO Status: RELEASED</span>' +
          '      <span class="font-mono text-[9px] text-amber-700 font-bold bg-white px-1.5 py-0.5 rounded border border-amber-200">Not Started</span>' +
          '    </div>';
      } else if (x.cur.pr) {
        holdPill =
          '    <div class="mt-2 py-0.5 px-2 rounded bg-blue-50 border border-blue-200 text-[10px] text-blue-800 flex items-center justify-between">';
        holdPill +=
          '      <span class="font-bold flex items-center gap-1"><i class="fas fa-file-invoice text-blue-600"></i> Has PR (PR #' +
          x.cur.pr +
          ")</span>";
        if (tglPr) {
          holdPill +=
            '      <span class="font-mono text-[9px] text-blue-700 font-semibold">since ' +
            tglPr +
            "</span>";
        }
        holdPill += "    </div>";
      }

      var durLabel = isWaitTeco
        ? "Pending TECO:"
        : isPrev
          ? "Durasi PM:"
          : isReleased
            ? "Waiting Since:"
            : "Downtime Duration:";
      var durColor = isWaitTeco
        ? "text-blue-600"
        : isHold
          ? "text-amber-600"
          : isPrev
            ? "text-indigo-600"
            : isReleased
              ? "text-amber-600"
              : "text-rose-600";

      var h = "";
      h += '<div onclick="window.cncOpenModal(' + x.id + ')" ';
      h +=
        'class="bg-white rounded-xl border-2 ' +
        borderCls +
        " shadow-sm hover:shadow-md transition-all p-3.5 cursor-pointer relative overflow-hidden flex flex-col justify-between" +
        '">';
      h +=
        '  <div class="h-1.5 absolute top-0 left-0 right-0 ' +
        topBarBg +
        '"></div>';
      h += "  <div>";
      h +=
        '    <div class="flex items-center justify-between gap-1 mb-1.5">';
      h +=
        '      <span class="font-mono text-[11px] font-bold text-slate-500">' +
        x.code +
        "</span>";
      h +=
        '      <span class="inline-flex items-center gap-1 px-1.5 py-0.5 rounded text-[10px] font-extrabold ' +
        badgeCls +
        ' border uppercase">';
      h += "        " + dotCls + badgeLabel;
      h += "      </span>";
      h += "    </div>";
      h +=
        '    <h4 class="text-xs font-black text-slate-800 leading-snug line-clamp-1">' +
        x.name +
        "</h4>";
      h +=
        '    <p class="text-[10px] text-slate-400 font-mono mt-0.5">' +
        x.floc +
        "</p>";
      h += holdPill;
      h += "  </div>";
      h +=
        '  <div class="mt-3 pt-2.5 border-t border-slate-100 space-y-1.5 text-[11px]">';
      h += '    <div class="flex justify-between items-center">';
      h +=
        '      <span class="text-slate-400 text-[10px]">Sebab:</span>';
      h +=
        '      <span class="font-bold ' +
        (isWaitTeco ? "text-blue-600" : isPrev ? "text-indigo-600" : "text-rose-600") +
        ' truncate max-w-[130px]">' +
        x.cur.reason +
        "</span>";
      h += "    </div>";
      h += '    <div class="flex justify-between items-center">';
      h +=
        '      <span class="text-slate-400 text-[10px]">Technician:</span>';
      h +=
        '      <span class="font-semibold text-slate-700 truncate max-w-[130px]">' +
        x.cur.operator +
        "</span>";
      h += "    </div>";
      h += '    <div class="flex justify-between items-center">';
      h +=
        '      <span class="text-slate-400 text-[10px]">Status:</span>';
      h += "      " + repairBadge;
      h += "    </div>";
      h +=
        '    <div class="flex justify-between items-center pt-1 font-mono">';
      h +=
        '      <span class="text-slate-400 text-[10px]">' +
        durLabel +
        "</span>";
      h +=
        '      <span class="font-black ' +
        durColor +
        ' text-xs" data-since="' +
        x.cur.since +
        '">';
      h += "        " + fmtDur(now() - x.cur.since);
      h += "      </span>";
      h += "    </div>";
      h += "  </div>";
      h += "</div>";
      return h;
    }

    var hr = "";
    hr += '<div onclick="window.cncOpenModal(' + x.id + ')" ';
    hr +=
      'class="bg-white rounded-xl border border-slate-200 shadow-sm hover:shadow-md hover:border-blue-400 transition-all p-3.5 cursor-pointer relative overflow-hidden flex flex-col justify-between">';
    hr +=
      '  <div class="h-1 absolute top-0 left-0 right-0 bg-emerald-500"></div>';
    hr += "  <div>";
    hr +=
      '    <div class="flex items-center justify-between gap-1 mb-1.5">';
    hr +=
      '      <span class="font-mono text-[11px] font-bold text-slate-500">' +
      x.code +
      "</span>";
    hr +=
      '      <span class="inline-flex items-center gap-1 px-1.5 py-0.5 rounded text-[10px] font-extrabold bg-emerald-50 text-emerald-700 border border-emerald-200 uppercase">';
    hr +=
      '        <span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span> RUNNING';
    hr += "      </span>";
    hr += "    </div>";
    hr +=
      '    <h4 class="text-xs font-bold text-slate-800 leading-snug line-clamp-1">' +
      x.name +
      "</h4>";
    hr +=
      '    <p class="text-[10px] text-slate-400 font-mono mt-0.5">' +
      x.floc +
      "</p>";
    hr += "  </div>";
    hr +=
      '  <div class="mt-3 pt-2.5 border-t border-slate-100 flex justify-between items-center text-[11px]">';
    hr +=
      '    <span class="text-slate-400 text-[10px]">Technician:</span>';
    hr +=
      '    <span class="font-semibold text-slate-600 truncate max-w-[120px]">' +
      techName +
      "</span>";
    hr += "  </div>";
    hr += "</div>";
    return hr;
  }

  function renderMachineSection(
    title,
    badgeHtml,
    noteHtml,
    machines,
    theme,
    isMonthly
  ) {
    if (!machines || machines.length === 0) return "";

    var contentHtml = "";
    if (isMonthly) {
      var monthMap = {};
      var monthKeys = [];
      machines.forEach(function (m) {
        var mInfo = getMachineMonthInfo(m);
        if (!monthMap[mInfo.key]) {
          monthMap[mInfo.key] = {
            info: mInfo,
            list: []
          };
          monthKeys.push(mInfo.key);
        }
        monthMap[mInfo.key].list.push(m);
      });

      monthKeys.sort(function (a, b) {
        return monthMap[b].info.sortKey - monthMap[a].info.sortKey;
      });

      monthKeys.forEach(function (k, idx) {
        var group = monthMap[k];
        var grpCards = group.list.map(renderSingleMachineCard).join("");
        var isCur = group.info.isCurrent;

        var headerCls = isCur
          ? "bg-emerald-50/90 border-emerald-200 text-emerald-900"
          : "bg-slate-100/90 border-slate-200 text-slate-800";
        var badgeCls = isCur
          ? "bg-emerald-600 text-white"
          : "bg-slate-700 text-white";
        var tagHtml = isCur
          ? '<span class="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-extrabold bg-emerald-100 text-emerald-800 border border-emerald-300">' +
            '<span class="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-ping"></span> Bulan Berjalan / Aktif Hari Ini</span>'
          : '<span class="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-semibold bg-white text-slate-600 border border-slate-200">' +
            '<i class="fas fa-clock-rotate-left text-[9px] text-slate-400"></i> Pemantauan Part / Arsip WO</span>';

        contentHtml +=
          '<div class="' + (idx > 0 ? 'mt-4 pt-3.5 border-t border-slate-200/90' : '') + '">' +
          '  <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-1.5 mb-2.5 p-2 rounded-xl border ' + headerCls + '">' +
          '    <div class="flex items-center gap-2 flex-wrap">' +
          '      <span class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-lg text-xs font-black ' + badgeCls + ' shadow-2xs">' +
          '        <i class="fas fa-calendar-alt text-[10px]"></i> ' + group.info.monthName + ' ' + (group.info.year || '') +
          '      </span>' +
          '      ' + tagHtml +
          '    </div>' +
          '    <div class="text-[11px] font-bold text-slate-600 font-mono px-2">' +
          '      ' + group.list.length + ' Mesin' +
          '    </div>' +
          '  </div>' +
          '  <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-3">' +
          grpCards +
          '  </div>' +
          '</div>';
      });
    } else {
      var cards = machines.map(renderSingleMachineCard).join("");
      contentHtml =
        '<div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-3">' +
        cards +
        '</div>';
    }

    return (
      '<div class="bg-slate-50/70 p-3.5 rounded-2xl border ' +
      theme.border +
      ' space-y-3 font-sans shadow-2xs">' +
      '  <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-1.5 pb-2 border-b ' +
      theme.borderB +
      '">' +
      '    <div class="flex items-center gap-2 flex-wrap">' +
      badgeHtml +
      '      <h3 class="text-xs font-black uppercase tracking-wider ' +
      theme.text +
      ' font-sans">' +
      title +
      "      </h3>" +
      '      <span class="px-2 py-0.5 rounded-full text-[10px] font-extrabold ' +
      theme.badgeBg +
      " " +
      theme.badgeText +
      " border " +
      theme.badgeBorder +
      '">' +
      machines.length +
      " Machines" +
      "      </span>" +
      "    </div>" +
      '    <div class="text-[11px] ' +
      theme.noteText +
      ' font-medium">' +
      noteHtml +
      "    </div>" +
      "  </div>" +
      contentHtml +
      "</div>"
    );
  }

  function updateMonthFilterBar() {
    var bar = document.getElementById("cnc_month_filter_bar");
    var pillsContainer = document.getElementById("cnc_month_pills");
    if (!bar || !pillsContainer) return;

    var allMonthMap = {};
    var allMonthKeys = [];
    var totalWithWo = 0;

    state.machines.forEach(function (m) {
      if (m.cur) {
        var info = getMachineMonthInfo(m);
        if (info.key && info.key !== "no_date" && info.key !== "other") {
          totalWithWo++;
          if (!allMonthMap[info.key]) {
            allMonthMap[info.key] = {
              info: info,
              count: 0
            };
            allMonthKeys.push(info.key);
          }
          allMonthMap[info.key].count++;
        }
      }
    });

    allMonthKeys.sort(function (a, b) {
      return allMonthMap[b].info.sortKey - allMonthMap[a].info.sortKey;
    });

    var h = "";
    var isAllActive = curMonthFilter === "all";
    h += '<button type="button" onclick="window.cncSetMonthFilter(\'all\')" ';
    h += 'class="whitespace-nowrap px-3 py-1.5 rounded-lg text-xs font-bold transition-all cursor-pointer flex items-center gap-1.5 ' +
         (isAllActive
           ? 'bg-slate-900 text-white shadow-xs'
           : 'bg-slate-100 hover:bg-slate-200 text-slate-700') + '">';
    h += '<i class="fas fa-layer-group text-[10px]"></i> Semua Bulan (' + totalWithWo + ')';
    h += '</button>';

    allMonthKeys.forEach(function (k) {
      var item = allMonthMap[k];
      var isActive = curMonthFilter === k;
      var isCur = item.info.isCurrent;

      var btnStyle = "";
      if (isActive) {
        btnStyle = isCur
          ? "bg-emerald-600 text-white shadow-xs font-black"
          : "bg-blue-600 text-white shadow-xs font-black";
      } else {
        btnStyle = isCur
          ? "bg-emerald-50 hover:bg-emerald-100 text-emerald-800 border border-emerald-300 font-bold"
          : "bg-slate-50 hover:bg-slate-100 text-slate-700 border border-slate-200 font-bold";
      }

      h += '<button type="button" onclick="window.cncSetMonthFilter(\'' + k + '\')" ';
      h += 'class="whitespace-nowrap px-2.5 py-1.5 rounded-lg text-xs transition-all cursor-pointer flex items-center gap-1.5 ' + btnStyle + '">';
      if (isCur) {
        h += '<span class="w-2 h-2 rounded-full bg-emerald-400 animate-pulse"></span> ';
        h += item.info.monthName + ' ' + item.info.year + ' (Bulan Berjalan) ';
      } else {
        h += '<i class="fas fa-calendar-day text-[10px] text-slate-400"></i> ';
        h += item.info.monthName + ' ' + item.info.year + ' ';
      }
      h += '<span class="px-1.5 py-0.2 rounded-full text-[10px] ' +
           (isActive ? 'bg-white/30 text-white' : 'bg-slate-200 text-slate-700') + '">' +
           item.count + '</span>';
      h += '</button>';
    });

    pillsContainer.innerHTML = h;
  }

  window.cncSetMonthFilter = function (mKey) {
    curMonthFilter = mKey;
    renderLive();
  };

  function renderLive() {
    if (!state) return;
    updateHeaderStats();
    updateMonthFilterBar();

    var filterBanner = document.getElementById("cnc_active_filter_bar");
    var filterLabel = document.getElementById("cnc_active_filter_label");
    var resetBtn = document.getElementById("btn_reset_filter");
    if (filterBanner && filterLabel) {
      if (curFilter !== "all" || curQuery) {
        filterBanner.classList.remove("hidden");
        var fNames = {
          run: "Running (Normal Operation)",
          progress: "Active Breakdown (Not Started & In Progress)",
          released: "Breakdown Not Started (Awaiting Technician)",
          preventive: "Preventive Maintenance (PM Routine)",
          hold: "Breakdown On Hold (Awaiting Part / PO)",
          wait_teco: "Work Completed (Pending TECO SAP)",
          stop: "All Machines Stopped",
        };
        var lbl = fNames[curFilter] || curFilter;
        if (curQuery) lbl += ' | Kata Kunci: "' + curQuery + '"';
        filterLabel.textContent = lbl;
        if (resetBtn) resetBtn.classList.remove("hidden");
      } else {
        filterBanner.classList.add("hidden");
        if (resetBtn) resetBtn.classList.add("hidden");
      }
    }

    var q = curQuery.trim().toLowerCase();
    var filtered = state.machines.filter(function (x) {
      var cat = getMachineCategory(x);
      if (curFilter === "run" && cat !== "run") return false;
      if (curFilter === "stop" && x.status !== "stop") return false;
      if (curFilter === "progress" && cat !== "progress" && cat !== "released") return false;
      if (curFilter === "released" && cat !== "released") return false;
      if (curFilter === "preventive" && cat !== "preventive") return false;
      if (curFilter === "hold" && (cat !== "hold" && cat !== "hold_run" && cat !== "hold_stop")) return false;
      if (curFilter === "wait_teco" && cat !== "wait_teco") return false;
      if (curMonthFilter !== "all") {
        if (!x.cur) return false;
        var mInfo = getMachineMonthInfo(x);
        if (mInfo.key !== curMonthFilter) return false;
      }
      if (q) {
        var codeMatch = x.code.toLowerCase().indexOf(q) !== -1;
        var nameMatch = x.name.toLowerCase().indexOf(q) !== -1;
        if (!codeMatch && !nameMatch) return false;
      }
      return true;
    });

    var grid = document.getElementById("cnc_machine_grid");
    if (!grid) return;
    if (filtered.length === 0) {
      grid.innerHTML =
        '<div class="text-center py-12 text-slate-400 font-mono text-sm bg-white rounded-xl border border-slate-200">' +
        "No CNC machine matches the filter / search.</div>";
      return;
    }

    var releasedList = [];
    var inProgList = [];
    var prevList = [];
    var holdList = [];
    var waitTecoList = [];
    var runList = [];

    filtered.forEach(function (m) {
      var cat = getMachineCategory(m);
      if (cat === "released") releasedList.push(m);
      else if (cat === "progress") inProgList.push(m);
      else if (cat === "preventive") prevList.push(m);
      else if (cat === "hold" || cat === "hold_run" || cat === "hold_stop") holdList.push(m);
      else if (cat === "wait_teco") waitTecoList.push(m);
      else runList.push(m);
    });

    var sortFn = function (a, b) {
      return a.id - b.id;
    };
    releasedList.sort(sortFn);
    inProgList.sort(sortFn);
    prevList.sort(sortFn);
    holdList.sort(sortFn);
    waitTecoList.sort(sortFn);
    runList.sort(sortFn);

    var sectionsHtml = "";

    // 1. Breakdown Not Started (Awaiting Technician) Section
    if (
      (curFilter === "all" ||
        curFilter === "stop" ||
        curFilter === "progress" ||
        curFilter === "released") &&
      releasedList.length > 0
    ) {
      sectionsHtml += renderMachineSection(
        "Breakdown Not Started (Awaiting Technician)",
        '<i class="fas fa-clock text-amber-500 text-sm"></i>',
        '<span class="text-amber-700 font-bold"><i class="fas fa-user-clock text-amber-600"></i> WO released in SAP (Not yet physically started by technician)</span>',
        releasedList,
        {
          border: "border-amber-200 bg-amber-50/30",
          borderB: "border-amber-100",
          text: "text-amber-800",
          badgeBg: "bg-amber-100",
          badgeText: "text-amber-800",
          badgeBorder: "border-amber-300",
          noteText: "text-amber-700",
        },
        true
      );
    }

    // 2. In Progress Section
    if (
      (curFilter === "all" ||
        curFilter === "stop" ||
        curFilter === "progress") &&
      inProgList.length > 0
    ) {
      sectionsHtml += renderMachineSection(
        "Breakdown In Progress (Being Repaired)",
        '<span class="w-2.5 h-2.5 rounded-full bg-rose-500 animate-ping"></span>',
        '<span class="text-rose-600 font-bold"><i class="fas fa-wrench"></i> Machine fully stopped – under field repair</span>',
        inProgList,
        {
          border: "border-rose-200 bg-rose-50/30",
          borderB: "border-rose-100",
          text: "text-rose-800",
          badgeBg: "bg-rose-100",
          badgeText: "text-rose-800",
          badgeBorder: "border-rose-300",
          noteText: "text-rose-600",
        },
        true
      );
    }

    // 2. Preventive Maintenance (PM Terencana) Section
    if (
      (curFilter === "all" ||
        curFilter === "stop" ||
        curFilter === "preventive") &&
      prevList.length > 0
    ) {
      sectionsHtml += renderMachineSection(
        "Preventive Maintenance (Routine Maintenance Scheduled)",
        '<i class="fas fa-calendar-check text-indigo-500 text-sm"></i>',
        '<span class="text-indigo-800 font-medium"><i class="fas fa-clipboard-check text-indigo-600"></i> Preventive maintenance / scheduled periodic inspection</span>',
        prevList,
        {
          border: "border-indigo-200 bg-indigo-50/30",
          borderB: "border-indigo-100",
          text: "text-indigo-800",
          badgeBg: "bg-indigo-100",
          badgeText: "text-indigo-800",
          badgeBorder: "border-indigo-300",
          noteText: "text-indigo-700",
        },
        true
      );
    }

    // 2. On Hold Section
    if (
      (curFilter === "all" ||
        curFilter === "stop" ||
        curFilter === "hold") &&
      holdList.length > 0
    ) {
      sectionsHtml += renderMachineSection(
        "Breakdown On Hold (Awaiting Spare Part / PR)",
        '<i class="fas fa-pause-circle text-amber-500 text-sm"></i>',
        '<span class="text-amber-800 font-medium"><i class="fas fa-hourglass-half text-amber-600"></i> Repair paused, waiting for parts / purchasing PO</span>',
        holdList,
        {
          border: "border-amber-200 bg-amber-50/30",
          borderB: "border-amber-100",
          text: "text-amber-800",
          badgeBg: "bg-amber-100",
          badgeText: "text-amber-800",
          badgeBorder: "border-amber-300",
          noteText: "text-amber-700",
        },
        true
      );
    }

    // 3. Menunggu TECO Section
    if (
      (curFilter === "all" ||
        curFilter === "stop" ||
        curFilter === "wait_teco") &&
      waitTecoList.length > 0
    ) {
      sectionsHtml += renderMachineSection(
        "Work Completed (Pending TECO Release)",
        '<i class="fas fa-check-circle text-blue-500 text-sm"></i>',
        '<span class="text-blue-700 font-bold bg-blue-50 px-2 py-0.5 rounded border border-blue-200"><i class="fas fa-circle-check text-blue-600"></i> Machine Physically Back in Normal Operation</span>',
        waitTecoList,
        {
          border: "border-blue-200 bg-blue-50/30",
          borderB: "border-blue-100",
          text: "text-blue-800",
          badgeBg: "bg-blue-100",
          badgeText: "text-blue-800",
          badgeBorder: "border-blue-300",
          noteText: "text-blue-700",
        },
        true
      );
    }

    // 4. Running Section
    if (
      (curFilter === "all" || curFilter === "run") &&
      runList.length > 0
    ) {
      sectionsHtml += renderMachineSection(
        "Normal Operation (In Operation)",
        '<span class="w-2.5 h-2.5 rounded-full bg-emerald-500"></span>',
        '<span class="text-emerald-700 font-medium"><i class="fas fa-play text-emerald-500 text-[10px]"></i> Machine ready to operate & production running</span>',
        runList,
        {
          border: "border-emerald-200 bg-emerald-50/30",
          borderB: "border-emerald-100",
          text: "text-emerald-800",
          badgeBg: "bg-emerald-100",
          badgeText: "text-emerald-800",
          badgeBorder: "border-emerald-300",
          noteText: "text-emerald-700",
        }
      );
    }

    grid.innerHTML = sectionsHtml;
  }

  function renderDT() {
    var A = aggData();
    var bars = document.getElementById("cnc_dt_bars");
    if (!bars) return;

    var gs = GROUPS.map(function (g) {
      return { g: g, ms: A.grpTot[g.id] || 0 };
    })
      .filter(function (x) {
        return x.ms > 0;
      })
      .sort(function (a, b) {
        return b.ms - a.ms;
      });

    var mx = gs.length ? gs[0].ms : 1;
    if (gs.length === 0) {
      bars.innerHTML =
        '<div class="text-slate-400 text-xs py-4 text-center">No data yet' +
        " downtime tercatat pada shift ini.</div>";
    } else {
      bars.innerHTML = gs
        .map(function (item) {
          var g = item.g;
          var ms = item.ms;
          var c = G_COLORS[g.id] || G_COLORS.other;
          var pct = Math.round((ms / (A.totalDown || 1)) * 100);
          var b = "";
          b += '<div class="space-y-1">';
          b +=
            '  <div class="flex justify-between text-xs font-bold">';
          b +=
            '    <span class="text-slate-700 flex items-center gap-1.5">';
          b +=
            '      <span class="w-2.5 h-2.5 rounded-sm" style="background:' +
            c.bar +
            '"></span> ' +
            g.label;
          b += "    </span>";
          b +=
            '    <span class="font-mono text-slate-600">' +
            fmtHM(ms) +
            ' <span class="text-slate-400 font-normal">(' +
            pct +
            "%)</span></span>";
          b += "  </div>";
          b +=
            '  <div class="w-full bg-slate-100 rounded-full h-2 overflo' +
            'w-hidden">';
          b +=
            '    <div class="h-full rounded-full transition-all duratio' +
            'n-500" style="width:' +
            (ms / mx) * 100 +
            "%; background:" +
            c.bar +
            '"></div>';
          b += "  </div>";
          b += "</div>";
          return b;
        })
        .join("");
    }

    var rows = A.per
      .filter(function (w) {
        return w.allDown > 0;
      })
      .sort(function (a, b) {
        return b.allDown - a.allDown;
      });
    var tbody = document.getElementById("cnc_dt_table_body");
    if (!tbody) return;
    if (rows.length === 0) {
      tbody.innerHTML =
        '<tr><td colspan="5" class="text-center py-6 text-slate-400">Be' +
        "lum ada work center yang terdampak downtime.</td></tr>";
    } else {
      tbody.innerHTML = rows
        .map(function (w) {
          var tr = "";
          tr +=
            '<tr class="hover:bg-slate-50 transition-colors">';
          tr +=
            '  <td class="py-2.5 px-4 font-bold text-slate-800">' +
            w.m.name +
            ' <span class="text-slate-400 font-normal font-mono text-[1' +
            '1px] block">' +
            w.m.code +
            " * " +
            (w.m.assignedTech ||
              (TECHS[w.m.owner % TECHS.length]
                ? TECHS[w.m.owner % TECHS.length].name
                : "Regu Mekanik")) +
            "</span></td>";
          tr +=
            '  <td class="py-2.5 px-4 text-right font-mono font-bold te' +
            'xt-slate-800">' +
            fmtHM(w.allDown) +
            "</td>";
          tr +=
            '  <td class="py-2.5 px-4 text-right font-mono font-bold te' +
            'xt-rose-600">' +
            (w.bdDown ? fmtHM(w.bdDown) : "-") +
            "</td>";
          tr +=
            '  <td class="py-2.5 px-4 text-right font-mono text-slate-500">' +
            (w.allDown - w.bdDown
              ? fmtHM(w.allDown - w.bdDown)
              : "-") +
            "</td>";
          tr +=
            '  <td class="py-2.5 px-4 text-right font-mono text-slate-600">' +
            w.allStops +
            " kali</td>";
          tr += "</tr>";
          return tr;
        })
        .join("");
    }
  }

  function renderPerf() {
    var A = aggData();
    var per = A.per;

    var best = per
      .slice()
      .sort(function (a, b) {
        return b.av - a.av || a.bdCount - b.bdCount;
      })
      .slice(0, 5);

    var worst = per
      .slice()
      .sort(function (a, b) {
        return b.bdCount - a.bdCount || b.bdDown - a.bdDown;
      })
      .slice(0, 5);

    var bestList = document.getElementById("cnc_perf_best_list");
    if (bestList) {
      bestList.innerHTML = best
        .map(function (w, i) {
          var item = "";
          item +=
            '<div class="py-2 flex justify-between items-center text-xs">';
          item += '  <div class="flex items-center gap-2">';
          item +=
            '    <span class="w-5 h-5 rounded-full bg-emerald-50 text-e' +
            "merald-700 font-bold text-[10px] flex items-center just" +
            'ify-center font-mono">' +
            (i + 1) +
            "</span>";
          item +=
            '    <div><span class="font-bold text-slate-800">' +
            w.m.name +
            '</span><span class="text-[10px] text-slate-400 font-mono b' +
            'lock">' +
            w.m.code +
            "</span></div>";
          item += "  </div>";
          item +=
            '  <span class="font-mono font-black text-emerald-600">' +
            w.av.toFixed(1) +
            "%</span>";
          item += "</div>";
          return item;
        })
        .join("");
    }

    var worstList = document.getElementById(
      "cnc_perf_worst_list",
    );
    if (worstList) {
      worstList.innerHTML = worst
        .map(function (w, i) {
          var item = "";
          item +=
            '<div class="py-2 flex justify-between items-center text-xs">';
          item += '  <div class="flex items-center gap-2">';
          item +=
            '    <span class="w-5 h-5 rounded-full bg-rose-50 text-rose' +
            "-700 font-bold text-[10px] flex items-center justify-ce" +
            'nter font-mono">' +
            (i + 1) +
            "</span>";
          item +=
            '    <div><span class="font-bold text-slate-800">' +
            w.m.name +
            '</span><span class="text-[10px] text-slate-400 font-mono b' +
            'lock">' +
            w.m.code +
            " * " +
            w.bdCount +
            "x breakdown</span></div>";
          item += "  </div>";
          item +=
            '  <span class="font-mono font-black text-rose-600">' +
            fmtDT(w.bdDown) +
            "</span>";
          item += "</div>";
          return item;
        })
        .join("");
    }

    var clusters = [
      {
        id: "kronis",
        label: "Kronis (Bad Actor)",
        color: "rose",
        desc: "Frequent & long downtime",
      },
      {
        id: "sering",
        label: "Sering (Singkat)",
        color: "amber",
        desc: "Bolak-balik rusak",
      },
      {
        id: "lama",
        label: "Jarang (Lama)",
        color: "blue",
        desc: "Sekali rusak berat",
      },
      {
        id: "stabil",
        label: "Stabil / Baik",
        color: "emerald",
        desc: "Nol / minim breakdown",
      },
    ];

    var clusterContainer = document.getElementById(
      "cnc_cluster_cards",
    );
    if (clusterContainer) {
      clusterContainer.innerHTML = clusters
        .map(function (c) {
          var cnt = per.filter(function (w) {
            return w.grp === c.id;
          }).length;
          var cl = "";
          cl +=
            '<div class="bg-white p-3.5 rounded-xl border border-slate-' +
            "200 shadow-sm border-l-4 border-l-" +
            c.color +
            '-500">';
          cl +=
            '  <p class="text-[10px] font-bold text-slate-400 uppercase' +
            ' tracking-wide">' +
            c.label +
            "</p>";
          cl +=
            '  <div class="text-2xl font-black text-slate-800 font-mono' +
            ' mt-0.5">' +
            cnt +
            "</div>";
          cl +=
            '  <p class="text-[10px] text-slate-400 mt-1">' +
            c.desc +
            "</p>";
          cl += "</div>";
          return cl;
        })
        .join("");
    }

    var paretoRows = Object.keys(A.causeTot)
      .map(function (n) {
        return { n: n, ms: A.causeTot[n] };
      })
      .sort(function (a, b) {
        return b.ms - a.ms;
      });
    var paretoTot =
      paretoRows.reduce(function (acc, b) {
        return acc + b.ms;
      }, 0) || 1;
    var paretoMx = paretoRows.length ? paretoRows[0].ms : 1;

    var paretoBars = document.getElementById("cnc_pareto_bars");
    if (paretoBars) {
      if (paretoRows.length === 0) {
        paretoBars.innerHTML =
          '<div class="text-slate-400 text-xs py-2 text-center">No data' +
          "da data breakdown untuk pareto.</div>";
      } else {
        paretoBars.innerHTML = paretoRows
          .map(function (r) {
            var pct = Math.round((r.ms / paretoTot) * 100);
            var pb = "";
            pb += '<div class="space-y-1">';
            pb +=
              '  <div class="flex justify-between text-xs font-bold tex' +
              't-slate-700">';
            pb += "    <span>" + r.n + "</span>";
            pb +=
              '    <span class="font-mono">' +
              fmtDT(r.ms) +
              " (" +
              pct +
              "%)</span>";
            pb += "  </div>";
            pb +=
              '  <div class="w-full bg-slate-100 rounded-full h-2 overf' +
              'low-hidden">';
            pb +=
              '    <div class="bg-rose-500 h-full rounded-full" style="' +
              "width:" +
              (r.ms / paretoMx) * 100 +
              '%"></div>';
            pb += "  </div>";
            pb += "</div>";
            return pb;
          })
          .join("");
      }
    }

    var perfTbody = document.getElementById(
      "cnc_perf_table_body",
    );
    if (perfTbody) {
      perfTbody.innerHTML = per
        .map(function (w) {
          var avColor =
            w.av >= 95 ? "text-emerald-600" : "text-amber-600";
          var grpCls =
            w.grp === "stabil"
              ? "bg-emerald-50 text-emerald-700 border border-emerald-200"
              : w.grp === "kronis"
                ? "bg-rose-50 text-rose-700 border border-rose-200"
                : "bg-amber-50 text-amber-700 border border-amber-200";
          var row = "";
          row +=
            '<tr class="hover:bg-slate-50 transition-colors">';
          row +=
            '  <td class="py-2 px-4 font-bold text-slate-800">' +
            w.m.name +
            ' <span class="text-slate-400 font-normal font-mono block t' +
            'ext-[10px]">' +
            w.m.code +
            "</span></td>";
          row +=
            '  <td class="py-2 px-4 text-right font-mono font-bold ' +
            avColor +
            '">' +
            w.av.toFixed(1) +
            "%</td>";
          row +=
            '  <td class="py-2 px-4 text-right font-mono">' +
            w.bdCount +
            "x</td>";
          row +=
            '  <td class="py-2 px-4 text-right font-mono text-slate-600">' +
            fmtDT(w.allDown) +
            "</td>";
          row +=
            '  <td class="py-2 px-4 text-right font-mono">' +
            (w.bdCount ? Math.round(w.mttr) + "m" : "-") +
            "</td>";
          row +=
            '  <td class="py-2 px-4 text-right font-mono">' +
            (w.bdCount ? Math.round(w.mtbf) + "j" : "-") +
            "</td>";
          row += '  <td class="py-2 px-4 text-center">';
          row +=
            '    <span class="px-2 py-0.5 rounded text-[10px] font-extr' +
            "abold uppercase " +
            grpCls +
            '">' +
            w.grp +
            "</span>";
          row += "  </td>";
          row += "</tr>";
          return row;
        })
        .join("");
    }

    var scatterSvg = document.getElementById("cnc_scatter_svg");
    if (scatterSvg) {
      var W = 640,
        H = 340,
        pL = 50,
        pR = 20,
        pT = 20,
        pB = 45;
      var maxBd = 8;
      per.forEach(function (d) {
        if (d.bdCount > maxBd) maxBd = d.bdCount;
      });
      var maxM = 240;
      per.forEach(function (d) {
        if (d.bdDown / 60000 > maxM) maxM = d.bdDown / 60000;
      });
      var yMax = Math.ceil(maxM / 60) * 60;
      if (yMax < 240) yMax = 240;

      var X = function (v) {
        return pL + (v / maxBd) * (W - pL - pR);
      };
      var Y = function (v) {
        return H - pB - (v / yMax) * (H - pB - pT);
      };

      var s = "";
      s +=
        '<rect x="' +
        X(FREQ_T) +
        '" y="' +
        pT +
        '" width="' +
        (W - pR - X(FREQ_T)) +
        '" height="' +
        (Y(DUR_T) - pT) +
        '" fill="#fee2e2" opacity="0.4" />';
      s +=
        '<line x1="' +
        pL +
        '" y1="' +
        pT +
        '" x2="' +
        pL +
        '" y2="' +
        (H - pB) +
        '" stroke="#cbd5e1" stroke-width="1.5" />';
      s +=
        '<line x1="' +
        pL +
        '" y1="' +
        (H - pB) +
        '" x2="' +
        (W - pR) +
        '" y2="' +
        (H - pB) +
        '" stroke="#cbd5e1" stroke-width="1.5" />';
      s +=
        '<line x1="' +
        X(FREQ_T) +
        '" y1="' +
        pT +
        '" x2="' +
        X(FREQ_T) +
        '" y2="' +
        (H - pB) +
        '" stroke="#f59e0b" stroke-dasharray="4 4" />';
      s +=
        '<line x1="' +
        pL +
        '" y1="' +
        Y(DUR_T) +
        '" x2="' +
        (W - pR) +
        '" y2="' +
        Y(DUR_T) +
        '" stroke="#f59e0b" stroke-dasharray="4 4" />';

      for (var v = 0; v <= maxBd; v += 2) {
        s +=
          '<text x="' +
          X(v) +
          '" y="' +
          (H - pB + 16) +
          '" fill="#64748b" font-size="10" font-family="monospace" text' +
          '-anchor="middle">' +
          v +
          "</text>";
      }
      for (var mVal = 0; mVal <= yMax; mVal += 120) {
        s +=
          '<text x="' +
          (pL - 8) +
          '" y="' +
          (Y(mVal) + 4) +
          '" fill="#64748b" font-size="10" font-family="monospace" text' +
          '-anchor="end">' +
          mVal +
          "</text>";
      }
      s +=
        '<text x="' +
        (pL + W - pR) / 2 +
        '" y="' +
        (H - 10) +
        '" fill="#475569" font-size="11" font-weight="bold" text-anchor' +
        '="middle">Machine Breakdown Frequency &rarr;</text>';
      s +=
        '<text x="16" y="' +
        (pT + H - pB) / 2 +
        '" fill="#475569" font-size="11" font-weight="bold" text-anchor' +
        '="middle" transform="rotate(-90 16 ' +
        (pT + H - pB) / 2 +
        ')">Breakdown Downtime (Minutes) &rarr;</text>';

      var rnd = mulberry32(11);
      per.forEach(function (d) {
        var jx = (rnd() - 0.5) * 8;
        var c =
          d.grp === "kronis"
            ? "#ef4444"
            : d.grp === "stabil"
              ? "#10b981"
              : "#f59e0b";
        s +=
          '<circle cx="' +
          (X(d.bdCount) + jx) +
          '" cy="' +
          Y(d.bdDown / 60000) +
          '" r="5" fill="' +
          c +
          '" stroke="#ffffff" stroke-width="1.5" class="hover:opacity-8' +
          '0 cursor-pointer">';
        s +=
          "<title>" +
          d.m.code +
          " - " +
          d.m.name +
          "&#10;Breakdown: " +
          d.bdCount +
          "x&#10;Downtime: " +
          fmtDT(d.bdDown) +
          "</title>";
        s += "</circle>";
      });
      scatterSvg.innerHTML = s;
    }
  }

  function getKmi1Sec(name) {
    var nm = (name || "").toUpperCase();
    if (
      nm.indexOf("ANNAS") !== -1 ||
      nm.indexOf("ANAS") !== -1 ||
      nm.indexOf("IRFAN") !== -1
    ) {
      return "Section Metal";
    }
    if (
      nm.indexOf("SULI") !== -1 ||
      nm.indexOf("SULIANTO") !== -1 ||
      nm.indexOf("FUAD") !== -1
    ) {
      return "Section Wood Working (WW)";
    }
    if (
      nm.indexOf("RUDY") !== -1 ||
      nm.indexOf("SADIO") !== -1
    ) {
      return "Section Paneling";
    }
    if (
      nm.indexOf("ROJI") !== -1 ||
      nm.indexOf("BUKY") !== -1
    ) {
      return "Section Sawmill, Slicer & Utilities";
    }
    if (
      nm.indexOf("ANTONI") !== -1
    ) {
      return "Section Factory Office & Utilities";
    }
    return "Section Metal";
  }

  function getKmi2Sec(name) {
    var nm = (name || "").toUpperCase();
    if (
      nm.indexOf("ANNAS") !== -1 ||
      nm.indexOf("ANAS") !== -1 ||
      nm.indexOf("IRFAN") !== -1
    ) {
      return "Section Metal";
    }
    if (
      nm.indexOf("SLAMET") !== -1 ||
      nm.indexOf("NASYEH") !== -1
    ) {
      return "Chair Section";
    }
    if (
      nm.indexOf("EKO") !== -1 ||
      nm.indexOf("JUDAN") !== -1 ||
      nm.indexOf("AJUDAN") !== -1
    ) {
      return "Finishing & Packing Section";
    }
    if (
      nm.indexOf("JAINUL") !== -1 ||
      nm.indexOf("ZAINUL") !== -1
    ) {
      return "Factory Office & Utilities";
    }
    return "Casegood Section";
  }

  function renderTech() {
    var picker = document.getElementById("cnc_tech_picker");
    if (!picker) return;

    var isK1 = window.activePlant === "1000";
    var isK2 = window.activePlant === "2000";

    var kpiSub = document.getElementById("cnc_kpi_subtitle");
    var kpiBadge = document.getElementById("cnc_kmi_status_badge");
    var kpiTxt = document.getElementById("cnc_kmi_status_text");
    if (kpiSub && kpiBadge && kpiTxt) {
      if (isK1) {
        kpiSub.textContent =
          "Skoring proporsional Floor-Target - Aktif 9 PIC KMI 1";
        kpiBadge.className =
          "inline-flex items-center gap-1.5 px-3 py-1 rounded-lg " +
          "text-xs font-bold bg-blue-50 text-blue-700 " +
          "border border-blue-200 w-fit";
        kpiTxt.textContent = "PIC Mapping: KMI 1 Resmi";
      } else if (isK2) {
        kpiSub.textContent =
          "Skoring proporsional Floor-Target - Aktif 11 PIC KMI 2";
        kpiBadge.className =
          "inline-flex items-center gap-1.5 px-3 py-1 rounded-lg " +
          "text-xs font-bold bg-emerald-50 text-emerald-700 " +
          "border border-emerald-200 w-fit";
        kpiTxt.textContent = "PIC Mapping: KMI 2 Resmi";
      } else {
        kpiSub.textContent =
          "Machine PIC mapping per section is not available for this Plant.";
        kpiBadge.className =
          "inline-flex items-center gap-1.5 px-3 py-1 rounded-lg " +
          "text-xs font-bold bg-amber-50 text-amber-700 " +
          "border border-amber-200 w-fit";
        kpiTxt.textContent = "PIC Mapping: Not Available";
      }
    }

    picker.innerHTML = TECHS.map(function (t, i) {
      var isActive = i === activeTechIdx;
      var bgClass = isActive
        ? "bg-blue-50 border-blue-300 text-blue-900 shadow-sm"
        : "bg-slate-50 border-slate-200 text-slate-700 hover:bg-slate-100";
      var secName = isK1
        ? getKmi1Sec(t.name)
        : isK2
          ? getKmi2Sec(t.name)
          : "Maintenance Technician";
      var badgeText = isK1
        ? "Regu " + (i + 1)
        : isK2
          ? "PIC " + (i + 1)
          : "Technician " + (i + 1);

      var tc = "";
      tc +=
        '<div onclick="window.cncSelectTech(' +
        i +
        ')" class="p-3 rounded-xl border transition-all cursor-pointer ' +
        bgClass +
        '">';
      tc += '  <div class="flex justify-between items-center">';
      tc +=
        '    <span class="text-xs font-bold">' +
        t.name +
        "</span>";
      tc +=
        '    <span class="text-[10px] font-mono bg-white px-2 py-0.5 ro' +
        'unded border border-slate-200 font-bold">' +
        badgeText +
        "</span>";
      tc += "  </div>";
      tc +=
        '  <p class="text-[11px] text-slate-500 mt-1">' +
        secName +
        "</p>";
      tc += "</div>";
      return tc;
    }).join("");

    var cur = TECHS[activeTechIdx] || TECHS[0];
    var scName = document.getElementById("tech_sc_name");
    var scWcs = document.getElementById("tech_sc_wcs");
    if (scName) scName.textContent = cur.name;
    if (scWcs) {
      scWcs.textContent = isK1
        ? "PIC In-Charge " +
          getKmi1Sec(cur.name) +
          " (KMI 1)"
        : isK2
          ? "PIC In-Charge " +
            getKmi2Sec(cur.name) +
            " (KMI 2)"
          : "Maintenance Technician Plant " +
            (window.activePlant || "2000");
    }

    var totalScore = 0,
      weightSum = 0;
    var barsHtml = KPIS.map(function (k) {
      var actualVal = 0;
      if (k.key === "av") actualVal = typeof cur.av !== "undefined" ? cur.av : 98.5;
      else if (k.key === "pm") actualVal = typeof cur.pm !== "undefined" ? cur.pm : 100;
      else if (k.key === "res") actualVal = typeof cur.res !== "undefined" ? cur.res : 100;
      else if (k.key === "resp") actualVal = typeof cur.resp !== "undefined" ? cur.resp : 10;
      else if (k.key === "mttr") actualVal = typeof cur.mttr !== "undefined" ? cur.mttr : 0;
      else if (k.key === "mtbf") actualVal = typeof cur.mtbf !== "undefined" ? cur.mtbf : 350;
      else if (k.key === "repeat") actualVal = typeof cur.repeat !== "undefined" ? cur.repeat : 0;
      else if (k.key === "data") actualVal = typeof cur.data !== "undefined" ? cur.data : 100;
      else if (k.key === "safety") actualVal = typeof cur.safety !== "undefined" ? cur.safety : 100;

      var ratio = k.hi
        ? (actualVal - k.floor) / (k.tgt - k.floor)
        : (k.floor - actualVal) / (k.floor - k.tgt);
      ratio = Math.max(0, Math.min(ratio, 1));
      var score = ratio * k.w;
      totalScore += score;
      weightSum += k.w;

      var color =
        ratio >= 0.9
          ? "emerald"
          : ratio >= 0.75
            ? "amber"
            : "rose";
      var kh = "";
      kh += '<div class="space-y-1">';
      kh +=
        '  <div class="flex justify-between items-center text-xs">';
      kh += "    <div>";
      kh +=
        '      <span class="font-bold text-slate-800">' +
        k.k +
        "</span>";
      kh +=
        '      <span class="text-[10px] text-slate-400 block">Target: ' +
        k.tgt +
        k.u +
        " * Floor: " +
        k.floor +
        k.u +
        " (Bobot " +
        k.w +
        "%)</span>";
      kh += "    </div>";
      kh += '    <div class="text-right font-mono">';
      kh +=
        '      <span class="font-black text-slate-800">' +
        actualVal +
        k.u +
        "</span>";
      kh +=
        '      <span class="text-[10px] text-' +
        color +
        '-600 font-bold ml-1.5">(' +
        (ratio * 100).toFixed(0) +
        "%)</span>";
      kh += "    </div>";
      kh += "  </div>";
      kh +=
        '  <div class="w-full bg-slate-100 rounded-full h-2 overflow-hi' +
        'dden">';
      kh +=
        '    <div class="h-full rounded-full bg-' +
        color +
        '-500 transition-all duration-500" style="width:' +
        ratio * 100 +
        '%"></div>';
      kh += "  </div>";
      kh += "</div>";
      return kh;
    }).join("");

    var barsContainer = document.getElementById("tech_sc_bars");
    if (barsContainer) barsContainer.innerHTML = barsHtml;

    var finalScore = Math.round(
      (totalScore / (weightSum || 1)) * 100,
    );
    var scoreEl = document.getElementById("tech_sc_score");
    var ragEl = document.getElementById("tech_sc_rag");
    if (scoreEl) scoreEl.textContent = finalScore;
    if (ragEl) {
      if (finalScore >= 90) {
        ragEl.textContent = "GREEN / SANGAT BAIK";
        ragEl.className =
          "px-2.5 py-0.5 rounded text-[10px] font-extrabold tracking-wi" +
          "der uppercase mt-1 inline-block bg-emerald-100 text-emera" +
          "ld-800";
      } else if (finalScore >= 75) {
        ragEl.textContent = "AMBER / CUKUP";
        ragEl.className =
          "px-2.5 py-0.5 rounded text-[10px] font-extrabold tracking-wi" +
          "der uppercase mt-1 inline-block bg-amber-100 text-amber-8" +
          "00";
      } else {
        ragEl.textContent = "RED / PERLU PERBAIKAN";
        ragEl.className =
          "px-2.5 py-0.5 rounded text-[10px] font-extrabold tracking-wi" +
          "der uppercase mt-1 inline-block bg-rose-100 text-rose-800";
      }
    }
  }

  function renderLog() {
    var logList = document.getElementById("cnc_log_list");
    if (!logList) return;

    var logs = [];
    state.machines.forEach(function (m) {
      if (m.cur) {
        logs.push({
          code: m.code,
          name: m.name,
          grp: m.cur.grp,
          reason: m.cur.reason,
          operator: m.cur.operator,
          since: m.cur.since,
          dur: now() - m.cur.since,
          isOpen: true,
        });
      }
    });

    state.stops.slice(0, 30).forEach(function (s) {
      var m = state.machines[s.wc] || {
        code: "CNC-" + s.wc,
        name: "CNC Machining " + s.wc,
      };
      logs.push({
        code: m.code,
        name: m.name,
        grp: s.grp,
        reason: s.reason,
        operator: s.operator,
        since: s.start,
        dur: s.dur,
        isOpen: false,
      });
    });

    logs.sort(function (a, b) {
      return b.since - a.since;
    });

    logList.innerHTML = logs
      .map(function (l) {
        var c = G_COLORS[l.grp] || G_COLORS.other;
        var grpInfo = GMAP[l.grp] || GMAP.other;
        var durBadge = l.isOpen
          ? '<span class="text-rose-600 font-bold block text-[10px]">MA' +
            "SHIFT STOP</span>"
          : '<span class="text-slate-400 font-normal block text-[10px]"' +
            ">Completed</span>";

        var lh = "";
        lh +=
          '<div class="p-3.5 flex items-center justify-between gap-3 ho' +
          'ver:bg-slate-50 transition-colors">';
        lh += '  <div class="flex items-center gap-3">';
        lh +=
          '    <div class="w-2 h-10 rounded-full shrink-0" style="backg' +
          "round:" +
          c.bar +
          '"></div>';
        lh += "    <div>";
        lh += '      <div class="flex items-center gap-2">';
        lh +=
          '        <span class="font-mono text-xs font-bold text-slate-' +
          '800">' +
          l.code +
          "</span>";
        lh +=
          '        <span class="text-xs font-semibold text-slate-600">' +
          l.name +
          "</span>";
        lh +=
          '        <span class="px-2 py-0.5 rounded text-[9px] font-ext' +
          'rabold uppercase" style="background:' +
          c.bg +
          "; color:" +
          c.text +
          '">' +
          grpInfo.label +
          "</span>";
        lh += "      </div>";
        lh +=
          '      <div class="text-xs font-bold text-slate-700 mt-0.5">' +
          l.reason +
          "</div>";
        lh +=
          '      <div class="text-[10px] text-slate-400 font-mono mt-0.' +
          '5">Technician: ' +
          l.operator +
          " * Mulai: " +
          new Date(l.since).toLocaleTimeString("id-ID") +
          "</div>";
        lh += "    </div>";
        lh += "  </div>";
        lh += '  <div class="text-right font-mono shrink-0">';
        lh +=
          '    <span class="text-xs font-black ' +
          (l.isOpen ? "text-rose-600" : "text-slate-700") +
          '">' +
          fmtDur(l.dur) +
          "</span>";
        lh += "    " + durBadge;
        lh += "  </div>";
        lh += "</div>";
        return lh;
      })
      .join("");
  }

  var CNC_CATALOG_DATA = {
    t5: {
      type: "5",
      name: "Object Part",
      en: "Object Part",
      color: "#2f6f9e",
      groups: [
        {
          code: "CNC-SPDL",
          label: "Spindle",
          codes: [
            ["SPDL-01", "Spindle motor"],
            ["SPDL-02", "Spindle bearing"],
            ["SPDL-03", "Collet / tool holder (HSK/ISO)"],
            ["SPDL-04", "Drawbar / clamping unit"],
            ["SPDL-05", "Spindle cooling / fan"],
            ["SPDL-06", "Spindle encoder"]
          ]
        },
        {
          code: "CNC-ATC",
          label: "Automatic Tool Changer",
          codes: [
            ["ATC-01", "Tool magazine / carousel"],
            ["ATC-02", "Gripper arm"],
            ["ATC-03", "Tool clamp cylinder"],
            ["ATC-04", "Tool sensor / proximity switch"],
            ["ATC-05", "Magazine drive motor"]
          ]
        },
        {
          code: "CNC-AXIS",
          label: "Axis / Motion (X-Y-Z)",
          codes: [
            ["AXIS-01", "Servo motor X/Y/Z"],
            ["AXIS-02", "Ball screw"],
            ["AXIS-03", "Linear guide / rail"],
            ["AXIS-04", "Rack & pinion"],
            ["AXIS-05", "Coupling"],
            ["AXIS-06", "Encoder / linear scale"],
            ["AXIS-07", "Limit / home switch"]
          ]
        },
        {
          code: "CNC-VAC",
          label: "Vacuum System",
          codes: [
            ["VAC-01", "Vacuum pump"],
            ["VAC-02", "Vacuum valve / manifold"],
            ["VAC-03", "Vacuum table / pods"],
            ["VAC-04", "Seal / gasket"],
            ["VAC-05", "Vacuum sensor / gauge"]
          ]
        },
        {
          code: "CNC-PNEU",
          label: "Pneumatic",
          codes: [
            ["PNEU-01", "Air supply line"],
            ["PNEU-02", "FRL unit (filter/regulator/lubricator)"],
            ["PNEU-03", "Solenoid valve"],
            ["PNEU-04", "Pneumatic cylinder"],
            ["PNEU-05", "Air hose / fitting"],
            ["PNEU-06", "Pressure switch"]
          ]
        },
        {
          code: "CNC-ELEC",
          label: "Electrical / Power",
          codes: [
            ["ELEC-01", "Main supply / MCB"],
            ["ELEC-02", "Servo drive / amplifier"],
            ["ELEC-03", "VFD / inverter"],
            ["ELEC-04", "Contactor / relay"],
            ["ELEC-05", "Wiring / terminal"],
            ["ELEC-06", "PSU 24V / transformer"],
            ["ELEC-07", "Panel cooling fan"]
          ]
        },
        {
          code: "CNC-CTRL",
          label: "Controller / Software",
          codes: [
            ["CTRL-01", "CNC controller (NC unit)"],
            ["CTRL-02", "HMI / operator panel"],
            ["CTRL-03", "PLC"],
            ["CTRL-04", "I/O module"],
            ["CTRL-05", "Network / fieldbus"],
            ["CTRL-06", "NC program / parameter"]
          ]
        },
        {
          code: "CNC-LUBE",
          label: "Lubrication",
          codes: [
            ["LUBE-01", "Central lubrication pump"],
            ["LUBE-02", "Metering / distributor"],
            ["LUBE-03", "Lube line / nozzle"],
            ["LUBE-04", "Level sensor"]
          ]
        },
        {
          code: "CNC-DUST",
          label: "Dust Extraction",
          codes: [
            ["DUST-01", "Extraction fan / blower"],
            ["DUST-02", "Hood / duct"],
            ["DUST-03", "Filter / bag"],
            ["DUST-04", "Damper / gate"]
          ]
        },
        {
          code: "CNC-SAFE",
          label: "Safety",
          codes: [
            ["SAFE-01", "E-stop circuit"],
            ["SAFE-02", "Door / interlock"],
            ["SAFE-03", "Light curtain"],
            ["SAFE-04", "Safety relay"]
          ]
        }
      ]
    },
    tD: {
      type: "D",
      name: "Damage / Problem",
      en: "Damage",
      color: "#c8410c",
      groups: [
        {
          code: "DMG-MECH",
          label: "Mechanical",
          codes: [
            ["MECH-01", "Abnormal noise / vibration"],
            ["MECH-02", "Wear / worn component"],
            ["MECH-03", "Breakage / crack"],
            ["MECH-04", "Loose / misalignment"],
            ["MECH-05", "Jam / stuck"],
            ["MECH-06", "Excessive backlash / play"]
          ]
        },
        {
          code: "DMG-ELEC",
          label: "Electrical",
          codes: [
            ["DELE-01", "No power / dead"],
            ["DELE-02", "Short circuit / trip"],
            ["DELE-03", "Overheat"],
            ["DELE-04", "Signal loss / intermittent"],
            ["DELE-05", "Fuse / MCB blown"]
          ]
        },
        {
          code: "DMG-CTRL",
          label: "Control / Software",
          codes: [
            ["DCTL-01", "Alarm / fault code"],
            ["DCTL-02", "Servo error / overload"],
            ["DCTL-03", "Communication error"],
            ["DCTL-04", "Following / position error"],
            ["DCTL-05", "HMI freeze / no display"],
            ["DCTL-06", "Program error"]
          ]
        },
        {
          code: "DMG-PNV",
          label: "Pneumatic / Vacuum",
          codes: [
            ["DPNV-01", "Air / vacuum leak"],
            ["DPNV-02", "Low pressure / vacuum"],
            ["DPNV-03", "Valve not actuating"],
            ["DPNV-04", "Cylinder not moving"]
          ]
        },
        {
          code: "DMG-PROC",
          label: "Process / Quality",
          codes: [
            ["DPRC-01", "Poor cut quality / burn mark"],
            ["DPRC-02", "Dimension out of tolerance"],
            ["DPRC-03", "Tool breakage"],
            ["DPRC-04", "Workpiece slip (vacuum loss)"]
          ]
        },
        {
          code: "DMG-FLD",
          label: "Fluid / Lube",
          codes: [
            ["DFLD-01", "Lube starvation / low level"],
            ["DFLD-02", "Oil leak"],
            ["DFLD-03", "Cooling failure / overheat"]
          ]
        }
      ]
    },
    t2: {
      type: "2",
      name: "Penyebab",
      en: "Cause",
      color: "#6b4fb0",
      groups: [
        {
          code: "CAU-WEAR",
          label: "Wear & Tear",
          codes: [
            ["WEAR-01", "Normal wear / end of life"],
            ["WEAR-02", "Bearing worn"],
            ["WEAR-03", "Seal deterioration"],
            ["WEAR-04", "Consumable / tool worn"]
          ]
        },
        {
          code: "CAU-MAINT",
          label: "Maintenance Related",
          codes: [
            ["MNT-01", "Missed / overdue PM"],
            ["MNT-02", "Improper lubrication"],
            ["MNT-03", "Improper install / repair"],
            ["MNT-04", "Not retorqued / loose"]
          ]
        },
        {
          code: "CAU-OPER",
          label: "Operation Related",
          codes: [
            ["OPR-01", "Operator error / misuse"],
            ["OPR-02", "Overload / wrong feed-speed"],
            ["OPR-03", "Crash / collision"],
            ["OPR-04", "Wrong setup / fixture"]
          ]
        },
        {
          code: "CAU-ENV",
          label: "Environmental",
          codes: [
            ["ENV-01", "Dust contamination"],
            ["ENV-02", "Humidity / temperature"],
            ["ENV-03", "Power surge / fluctuation"],
            ["ENV-04", "Air contamination (water/oil)"]
          ]
        },
        {
          code: "CAU-MATL",
          label: "Material / Spare Part",
          codes: [
            ["MTL-01", "Defective spare part"],
            ["MTL-02", "Wrong spare part"],
            ["MTL-03", "Workpiece material defect"]
          ]
        },
        {
          code: "CAU-UNK",
          label: "Undetermined",
          codes: [
            ["UNK-01", "Unknown / under investigation"],
            ["UNK-02", "No fault found"]
          ]
        }
      ]
    },
    tA: {
      type: "A",
      name: "Aktivitas",
      en: "Activity",
      color: "#2f8f5b",
      groups: [
        {
          code: "ACT-REP",
          label: "Repair Action",
          codes: [
            ["ACT-01", "Replace component"],
            ["ACT-02", "Repair / rework"],
            ["ACT-03", "Adjust / align"],
            ["ACT-04", "Clean"],
            ["ACT-05", "Lubricate"],
            ["ACT-06", "Tighten / retorque"],
            ["ACT-07", "Reset / reboot"],
            ["ACT-08", "Reprogram / set parameter"],
            ["ACT-09", "Inspect only"]
          ]
        }
      ]
    }
  };

  var curCatTarget = "all";
  var curCatSearch = "";

  function renderCat() {
    var cCont = document.getElementById("cnc_cat_container");
    if (!cCont) return;

    if (!cCont.getAttribute("data-initialized")) {
      initCatEvents();
      cCont.setAttribute("data-initialized", "true");
    }

    var html = "";
    var totalCodes = 0;

    Object.keys(CNC_CATALOG_DATA).forEach(function (catKey) {
      var cat = CNC_CATALOG_DATA[catKey];
      var codeCount = cat.groups.reduce(function (s, g) {
        return s + g.codes.length;
      }, 0);
      totalCodes += codeCount;

      html += '<section class="cnc-type-block space-y-2.5 font-sans" id="cat_block_' +
        catKey + '">';
      html += '  <div class="flex items-baseline justify-between ' +
        'border-b-2 pb-1.5 gap-2" style="border-color:' + cat.color + '">';
      html += '    <div class="flex items-center gap-2 flex-wrap">';
      html += '      <span class="px-2 py-0.5 rounded text-[10px] ' +
        'font-sans font-bold text-white uppercase tracking-wider" ' +
        'style="background-color:' + cat.color + '">TYPE ' +
        cat.type + '</span>';
      html += '      <h3 class="text-sm font-black text-slate-800 ' +
        'tracking-tight font-sans">' + cat.name + '</h3>';
      html += '      <span class="text-xs font-sans text-slate-400 ' +
        'font-medium">' + cat.en + '</span>';
      html += '    </div>';
      html += '    <span class="text-xs font-sans text-slate-400 ' +
        'font-medium shrink-0">' + cat.groups.length + ' group • ' +
        codeCount + ' code</span>';
      html += '  </div>';

      html += '  <div class="grid grid-cols-1 md:grid-cols-2 ' +
        'lg:grid-cols-3 gap-3">';
      cat.groups.forEach(function (grp) {
        html += '    <div class="cnc-cat-group bg-white rounded-xl ' +
          'border border-slate-200 shadow-2xs overflow-hidden flex flex-col ' +
          'font-sans" style="border-left: 3px solid ' + cat.color + '">';
        html += '      <div class="px-3 py-2 bg-slate-50 border-b ' +
          'border-slate-100 flex items-center justify-between">';
        html += '        <span class="text-xs font-bold text-slate-800 font-sans">' +
          grp.label + '</span>';
        html += '        <span class="px-1.5 py-0.5 rounded bg-slate-200/80 ' +
          'font-sans text-[10px] font-bold text-slate-600">' +
          grp.code + '</span>';
        html += '      </div>';
        html += '      <ul class="divide-y divide-slate-50 p-1 flex-1 font-sans">';
        grp.codes.forEach(function (pair) {
          var c = pair[0];
          var d = pair[1];
          var searchStr = (c + " " + d).toLowerCase();
          html += '        <li class="cnc-cat-row px-2.5 py-1.5 rounded-lg ' +
            'flex items-center justify-between text-xs cursor-pointer ' +
            'hover:bg-slate-50 transition-all group font-sans" data-code="' + c +
            '" data-search="' + searchStr + '" data-c="' + c + '">';
          html += '          <div class="flex items-center gap-2 ' +
            'overflow-hidden">';
          html += '            <span class="font-sans font-extrabold shrink-0 ' +
            'text-[11px]" style="color:' + cat.color + '">' + c +
            '</span>';
          html += '            <span class="text-slate-700 truncate ' +
            'group-hover:text-slate-900 text-xs font-sans">' + d + '</span>';
          html += '          </div>';
          html += '          <span class="cnc-copied-badge text-[10px] ' +
            'font-bold text-emerald-600 opacity-0 group-hover:opacity-60 ' +
            'transition-all flex items-center gap-1 shrink-0 ml-1 font-sans">';
          html += '            <i class="fas fa-copy"></i>';
          html += '          </span>';
          html += '        </li>';
        });
        html += '      </ul>';
        html += '    </div>';
      });
      html += '  </div>';
      html += '</section>';
    });

    cCont.innerHTML = html;

    // Attach click copy event safely via addEventListener
    cCont.querySelectorAll(".cnc-cat-row").forEach(function (row) {
      row.onclick = function () {
        var code = row.getAttribute("data-c");
        window.cncCopyCode(row, code);
      };
    });

    var elTotal = document.getElementById("cnc_cat_total_codes");
    if (elTotal) elTotal.textContent = totalCodes;

    applyCatFilter();
  }

  window.cncCopyCode = function (el, code) {
    try {
      navigator.clipboard.writeText(code);
    } catch (e) {}
    var badge = el.querySelector(".cnc-copied-badge");
    if (badge) {
      badge.innerHTML = '<i class="fas fa-check"></i> Disalin';
      badge.className = "cnc-copied-badge text-[10px] font-bold " +
        "text-emerald-600 opacity-100 flex items-center gap-1 shrink-0 ml-1";
      setTimeout(function () {
        badge.innerHTML = '<i class="fas fa-copy"></i>';
        badge.className = "cnc-copied-badge text-[10px] font-bold " +
          "text-emerald-600 opacity-0 group-hover:opacity-60 " +
          "transition-all flex items-center gap-1 shrink-0 ml-1";
      }, 1500);
    }
  };

  function applyCatFilter() {
    var term = curCatSearch.trim().toLowerCase();
    var activeTab = curCatTarget;
    var anyVisible = false;

    document.querySelectorAll(".cnc-type-block").forEach(function (block) {
      var blockId = block.id.replace("cat_block_", "");
      var typeMatch = activeTab === "all" || activeTab === blockId;
      var blockHas = false;

      block.querySelectorAll(".cnc-cat-group").forEach(function (group) {
        var groupHas = false;
        group.querySelectorAll(".cnc-cat-row").forEach(function (row) {
          var searchStr = row.getAttribute("data-search") || "";
          var hit = typeMatch &&
            (term === "" || searchStr.indexOf(term) !== -1);
          row.style.display = hit ? "flex" : "none";
          if (hit) {
            groupHas = true;
            blockHas = true;
            anyVisible = true;
          }
        });
        group.style.display = groupHas ? "" : "none";
      });

      block.style.display = (typeMatch && blockHas) ? "" : "none";
    });

    var emptyEl = document.getElementById("cnc_cat_empty");
    if (emptyEl) emptyEl.style.display = anyVisible ? "none" : "block";
  }

  function initCatEvents() {
    var searchEl = document.getElementById("cnc_cat_search");
    if (searchEl) {
      searchEl.oninput = function () {
        curCatSearch = this.value;
        applyCatFilter();
      };
    }

    var tabContainer = document.getElementById("cnc_cat_tabs");
    if (tabContainer) {
      tabContainer.querySelectorAll(".cnc-cat-tab").forEach(function (btn) {
        btn.onclick = function () {
          curCatTarget = btn.getAttribute("data-cat-target");
          tabContainer.querySelectorAll(".cnc-cat-tab").forEach(function (b) {
            var isSel = b === btn;
            if (isSel) {
              b.className = "cnc-cat-tab px-3 py-1.5 text-xs font-mono " +
                "font-bold rounded-lg border transition-all cursor-pointer " +
                "bg-slate-900 text-white border-slate-900 shadow-xs " +
                "flex items-center gap-1.5";
            } else {
              b.className = "cnc-cat-tab px-3 py-1.5 text-xs font-mono " +
                "font-bold rounded-lg border transition-all cursor-pointer " +
                "bg-white text-slate-600 border-slate-200 " +
                "hover:border-slate-400 flex items-center gap-1.5";
            }
          });
          applyCatFilter();
        };
      });
    }
  }

  function renderActive() {
    updateHeaderStats();
    if (curTab === "live") renderLive();
    else if (curTab === "dt") renderDT();
    else if (curTab === "perf") renderPerf();
    else if (curTab === "tech") renderTech();
    else if (curTab === "log") renderLog();
    else if (curTab === "cat") renderCat();
  }

  // Global APIs on window
  window.cncSwitchView = function (tabKey) {
    curTab = tabKey;
    try {
      localStorage.setItem("cnc_suite_subtab", tabKey);
      var u = new URL(window.location);
      u.searchParams.set("subtab", tabKey);
      window.history.replaceState({}, "", u);
    } catch (e) {}

    var tabs = ["live", "dt", "perf", "tech", "log", "cat"];
    tabs.forEach(function (t) {
      var v = document.getElementById("cnc_view_" + t);
      if (v) v.style.display = t === tabKey ? "" : "none";
    });

    document
      .querySelectorAll(".cnc-tab-btn")
      .forEach(function (btn) {
        var isTarget = btn.dataset.v === tabKey;
        btn.className = isTarget
          ? "cnc-tab-btn whitespace-nowrap shrink-0 px-3 py-1.5 text-xs " +
            "font-bold rounded-lg transition-all flex items-center " +
            "gap-1.5 bg-blue-50 text-blue-600 border border-blue-200 " +
            "shadow-2xs font-sans"
          : "cnc-tab-btn whitespace-nowrap shrink-0 px-3 py-1.5 text-xs " +
            "font-bold rounded-lg transition-all flex items-center " +
            "gap-1.5 text-slate-600 hover:bg-slate-100 border " +
            "border-transparent font-sans";
      });

    renderActive();
  };

  window.cncOpenModal = function (id) {
    var x = state.machines[id];
    if (!x) return;
    var overlay = document.getElementById("cnc_modal_overlay");
    var badge = document.getElementById("cnc_modal_badge");
    var title = document.getElementById("cnc_modal_title");
    var body = document.getElementById("cnc_modal_body");
    if (!overlay || !badge || !title || !body) return;
    title.textContent = x.name + " (" + x.code + ")";

    var cat = getMachineCategory(x);
    if (cat === "run") {
      x.status = "run";
    }

    if (x.status === "stop" && cat !== "run") {
      var isHold = cat === "hold" || cat === "hold_run" || cat === "hold_stop";
      var isWaitTeco = cat === "wait_teco";
      var isPrev = cat === "preventive";
      var isReleased = cat === "released";
      var isBd = x.cur.grp === "breakdown";
      var inRepair = (isBd || isPrev) && (x.cur.repairStart || (x.cur.state || "").toUpperCase() === "PROGRESS");

      if (isWaitTeco) {
        badge.textContent = "PENDING TECO (PHYSICALLY DONE)";
        badge.className =
          "px-2 py-0.5 rounded text-[10px] font-extrabold uppercase tracking-wider bg-blue-100 text-blue-800";
      } else if (cat === "hold_run") {
        badge.textContent = "ON HOLD (MESIN BERJALAN / OPERASI SEMENTARA)";
        badge.className =
          "px-2 py-0.5 rounded text-[10px] font-extrabold uppercase tracking-wider bg-emerald-100 text-emerald-800 border border-emerald-300";
      } else if (cat === "hold_stop" || isHold) {
        badge.textContent = "ON HOLD (MESIN BERHENTI / DOWNTIME AKTIF)";
        badge.className =
          "px-2 py-0.5 rounded text-[10px] font-extrabold uppercase tracking-wider bg-rose-100 text-rose-800 border border-rose-300";
      } else if (isPrev) {
        badge.textContent = "PREVENTIVE MAINTENANCE (TERENCANA)";
        badge.className =
          "px-2 py-0.5 rounded text-[10px] font-extrabold uppercase tracking-wider bg-indigo-100 text-indigo-800";
      } else if (isReleased) {
        badge.textContent = "RELEASED (NOT STARTED BY TECHNICIAN)";
        badge.className =
          "px-2 py-0.5 rounded text-[10px] font-extrabold uppercase tracking-wider bg-amber-100 text-amber-800 border border-amber-300";
      } else {
        badge.textContent = "IN PROGRESS (UNDER REPAIR)";
        badge.className =
          "px-2 py-0.5 rounded text-[10px] font-extrabold uppercase tracking-wider bg-rose-100 text-rose-800";
      }

      var repairBtn =
        isBd && !inRepair && !isHold && !isWaitTeco
          ? '<button onclick="window.cncStartRepair(' +
            x.id +
            ')" class="w-full py-2.5 px-4 bg-amber-500 hover:bg-amber-6' +
            "00 text-white font-bold rounded-xl shadow-sm transition" +
            '-all flex items-center justify-center gap-2 text-xs"><i' +
            ' class="fas fa-wrench"></i> Mulai Perbaikan (Catat Wakt' +
            "u Respon)</button>"
          : "";

      var tglHoldM =
        x.cur.pr_d ||
        (x.cur.date
          ? x.cur.date.substr(6, 2) +
            "." +
            x.cur.date.substr(4, 2) +
            "." +
            x.cur.date.substr(0, 4)
          : "");

      var mb = "";
      if (isReleased) {
        mb +=
          '<div class="p-2.5 rounded-xl bg-amber-50 border border-amber-200 text-amber-900 text-xs font-medium flex items-start gap-2 mb-2">' +
          '  <i class="fas fa-clock text-amber-600 text-sm mt-0.5 shrink-0"></i>' +
          '  <div>' +
          '    <b class="font-bold text-amber-800">WO Status: RELEASED (Not Started)</b>' +
          '    <div class="text-[11px] text-amber-700 mt-0.5">Work order released in SAP but not yet physically started by the technician on the field.</div>' +
          '  </div>' +
          '</div>';
      } else if (isHold) {
        var prM = x.cur.pr ? " (No. PR: #" + x.cur.pr + ")" : "";
        mb +=
          '<div class="p-2.5 rounded-xl bg-amber-50 border border-amber-2' +
          '00 text-amber-900 text-xs font-medium flex items-start gap-2 ' +
          'mb-2">';
        mb +=
          '  <i class="fas fa-pause-circle text-amber-600 text-sm mt-0.5' +
          ' shrink-0"></i>';
        mb +=
          '  <div><b class="font-bold text-amber-800">Status: ON HOLD' +
          (tglHoldM ? ' since ' + tglHoldM : '') +
          prM +
          '</b><div class="text-[11px] text-amber-700 mt-0.5">Pekerjaa' +
          ' paused waiting for spare part. Downtime is excluded' +
          'nician on the field.</div></div>';
        mb += "</div>";
      } else if (x.cur.pr) {
        mb +=
          '<div class="p-2.5 rounded-xl bg-blue-50 border border-blue-2' +
          '00 text-blue-900 text-xs font-medium flex items-start gap-2 ' +
          'mb-2">';
        mb +=
          '  <i class="fas fa-file-invoice text-blue-600 text-sm mt-0.5' +
          ' shrink-0"></i>';
        mb +=
          '  <div><b class="font-bold text-blue-800">Terdapat PR Spare Part: #' +
          x.cur.pr +
          (tglHoldM ? ' (since ' + tglHoldM + ')' : '') +
          '</b><div class="text-[11px] text-blue-700 mt-0.5">Work Order ini memiliki reservasi / pembelian spare part terkait.</div></div>';
        mb += "</div>";
      }

      var rsnColor = isWaitTeco
        ? "text-blue-600"
        : isPrev
          ? "text-indigo-600"
          : "text-rose-600";

      mb +=
        '<div class="bg-slate-50 p-3.5 rounded-xl border border-slate-2' +
        '00 space-y-2 text-xs">';
      mb +=
        '  <div class="flex justify-between"><span class="text-slate-40' +
        '0">Kategori:</span><span class="font-bold text-slate-700">' +
        (isPrev ? "Preventive Maintenance (PM)" : ((x.cur.grp === "breakdown" || (x.cur.orderType || x.cur.auart) === "Z001") ? "Machine Breakdown" : x.cur.grp)) +
        "</span></div>";
      mb +=
        '  <div class="flex justify-between"><span class="text-slate-40' +
        '0">Alasan / Sebab:</span><span class="font-bold ' +
        rsnColor +
        '">' +
        x.cur.reason +
        "</span></div>";
      if (isHold) {
        var prDet = x.cur.pr ? " (PR #" + x.cur.pr + ")" : "";
        var sjkDet = tglHoldM ? " since " + tglHoldM : "";
        mb +=
          '  <div class="flex justify-between"><span class="text-slate-40' +
          '0">Status WO:</span><span class="font-bold text-amber-600' +
          '"><i class="fas fa-pause-circle"></i> ON HOLD' +
          sjkDet +
          prDet +
          '</span></div>';
      } else if (isWaitTeco) {
        var prNoteM2 = x.cur.pr ? ' <span class="font-bold text-blue-600">(PR #' + x.cur.pr + ')</span>' : '';
        mb +=
          '  <div class="flex justify-between"><span class="text-slate-40' +
          '0">Status WO:</span><span class="font-bold text-blue-600"><i class="fas fa-circle-check"></i> Ready / Pending TECO</span>' +
          prNoteM2 +
          '</div>';
      } else if (isPrev) {
        mb +=
          '  <div class="flex justify-between"><span class="text-slate-40' +
          '0">Status WO:</span><span class="font-bold text-indigo-600"><i class="fas fa-calendar-check"></i> Routine Maintenance Scheduled</span></div>';
      } else if (isReleased) {
        var prNoteM0 = x.cur.pr ? ' <span class="font-bold text-blue-600">(PR #' + x.cur.pr + ')</span>' : '';
        mb +=
          '  <div class="flex justify-between"><span class="text-slate-40' +
          '0">Status WO:</span><span class="font-bold text-amber-700"><i class="fas fa-user-clock"></i> RELEASED (Not Started)</span>' +
          prNoteM0 + '</div>';
      } else {
        var statLbl = inRepair
          ? '<span class="font-bold text-emerald-600"><i class="fas fa-wrench"></i> Under Repair</span>'
          : '<span class="font-bold text-rose-600"><i class="fas fa-tools"></i> Awaiting Technician</span>';
        var prNoteM = x.cur.pr ? ' <span class="font-bold text-blue-600">(PR #' + x.cur.pr + ')</span>' : '';
        mb +=
          '  <div class="flex justify-between"><span class="text-slate-40' +
          '0">Status WO:</span>' +
          statLbl + prNoteM +
          '</div>';
      }
      var mulaiStr =
        x.cur.fmt ||
        (x.cur.since
          ? new Date(x.cur.since).toLocaleDateString(
              "id-ID"
            ) +
            " " +
            new Date(x.cur.since).toLocaleTimeString(
              "id-ID"
            )
          : "-");
      var woUrl = x.cur.aufnr
        ? "viewer.htm?tab=WORKORDER&search=" +
          encodeURIComponent(x.cur.aufnr)
        : "";

      var woRowVal = "";
      if (x.cur.aufnr) {
        woRowVal =
          '<div class="flex items-center gap-1.5">' +
          '  <span class="font-mono font-bold text-slate-700">#' +
          x.cur.aufnr +
          "</span>" +
          '  <a href="' +
          woUrl +
          '" target="_blank" class="inline-flex items-center gap-1 ' +
          'px-2 py-0.5 rounded text-[10px] font-bold bg-blue-50 text-b' +
          'lue-600 border border-blue-200 hover:bg-blue-100 transition' +
          '-all">' +
          "    <span>Detail WO</span>" +
          '    <i class="fas fa-arrow-up-right-from-square text-[8px]">' +
          "</i>" +
          "  </a>" +
          "</div>";
      } else {
        woRowVal =
          '<span class="font-mono font-bold text-slate-700">-</span>';
      }

      var durLblM = isWaitTeco ? "Pending TECO:" : isPrev ? "PM Duration:" : "Downtime Duration:";
      var durColM = isWaitTeco ? "text-blue-600" : isPrev ? "text-indigo-600" : "text-rose-600";

      mb +=
        '  <div class="flex justify-between items-center"><span class="' +
        'text-slate-400">No. Work Order:</span>' +
        woRowVal +
        "</div>";
      mb +=
        '  <div class="flex justify-between"><span class="text-slate-40' +
        '0">Technician:</span><span class="font-semibold text-slate-70' +
        '0">' +
        x.cur.operator +
        "</span></div>";
      mb +=
        '  <div class="flex justify-between"><span class="text-slate-40' +
        '0">Mulai Berhenti:</span><span class="font-mono font-bold text' +
        '-rose-600">' +
        mulaiStr +
        "</span></div>";
      mb +=
        '  <div class="flex justify-between"><span class="text-slate-40' +
        '0">' + durLblM + '</span><span class="font-mono font-extrabold ' +
        durColM + '">' +
        fmtDur(now() - x.cur.since) +
        "</span></div>";
      mb += "</div>";

      var woBtn = x.cur.aufnr
        ? '<a href="' +
          woUrl +
          '" target="_blank" class="w-full py-2.5 px-4 bg-blue-600 hover' +
          ':bg-blue-700 text-white font-bold rounded-xl shadow-sm trans' +
          'ition-all flex items-center justify-center gap-2 text-xs">' +
          '<i class="fas fa-clipboard-list"></i> ' +
          "<span>Lihat Detail Work Order (#" +
          x.cur.aufnr +
          ")</span>" +
          '<i class="fas fa-arrow-up-right-from-square text-[9px] ml-0.' +
          '5"></i>' +
          "</a>"
        : "";

      mb += '<div class="space-y-2 pt-2">';
      if (woBtn) mb += "  " + woBtn;
      mb += "  " + repairBtn;
      mb +=
        '  <button onclick="window.cncResumeWork(' +
        x.id +
        ')" class="w-full py-2.5 px-4 bg-emerald-600 hover:bg-emerald-7' +
        "00 text-white font-bold rounded-xl shadow-sm transition-all" +
        ' flex items-center justify-center gap-2 text-xs">';
      mb +=
        '    <i class="fas fa-play"></i> Done - Resume Production';
      mb += "  </button>";
      mb += "</div>";
      body.innerHTML = mb;
    } else {
      badge.textContent = "BEROPERASI NORMAL";
      badge.className =
        "px-2 py-0.5 rounded text-[10px] font-extrabold uppercase track" +
        "ing-wider bg-emerald-100 text-emerald-800";

      var optionsGrp = GROUPS.map(function (g) {
        return (
          '<option value="' + g.id + '">' + g.label + "</option>"
        );
      }).join("");

      var mf = "";
      mf += '<div class="space-y-3 text-xs">';
      mf += "  <div>";
      mf +=
        '    <label class="block font-bold text-slate-700 mb-1">Kategor' +
        "Downtime / Failure:</label>";
      mf +=
        '    <select id="modal_sel_grp" class="w-full p-2 bg-slate-50 b' +
        "order border-slate-200 rounded-lg font-medium focus:ring-2 " +
        'focus:ring-blue-500 focus:bg-white" onchange="window.cncFil' +
        'lReasons()">';
      mf += "      " + optionsGrp;
      mf += "    </select>";
      mf += "  </div>";
      mf += "  <div>";
      mf +=
        '    <label class="block font-bold text-slate-700 mb-1">Detail ' +
        "Alasan Stop:</label>";
      mf +=
        '    <select id="modal_sel_rsn" class="w-full p-2 bg-slate-50 b' +
        "order border-slate-200 rounded-lg font-medium focus:ring-2 " +
        'focus:ring-blue-500 focus:bg-white"></select>';
      mf += "  </div>";
      mf += "  <div>";
      mf +=
        '    <label class="block font-bold text-slate-700 mb-1">Nama Op' +
        "erator / Pelapor:</label>";
      mf +=
        '    <input id="modal_inp_op" type="text" value="' +
        (lastOp || "Operator") +
        '" class="w-full p-2 bg-slate-50 border border-slate-200 rounde' +
        "d-lg font-medium focus:ring-2 focus:ring-blue-500 focus:bg-" +
        'white">';
      mf += "  </div>";
      mf +=
        '  <button onclick="window.cncStopWork(' +
        x.id +
        ')" class="w-full mt-2 py-2.5 px-4 bg-rose-600 hover:bg-rose-70' +
        "0 text-white font-bold rounded-xl shadow-sm transition-all " +
        'flex items-center justify-center gap-2 text-xs">';
      mf +=
        '    <i class="fas fa-stop"></i> Record Downtime (Stop Machine)';
      mf += "  </button>";
      mf += "</div>";
      body.innerHTML = mf;
      setTimeout(window.cncFillReasons, 10);
    }

    overlay.classList.remove("hidden");
    overlay.classList.add("flex");
  };

  window.cncFillReasons = function () {
    var grp = document.getElementById("modal_sel_grp");
    var rsn = document.getElementById("modal_sel_rsn");
    if (!grp || !rsn) return;
    var g = GMAP[grp.value] || GMAP.other;
    rsn.innerHTML = g.reasons
      .map(function (r) {
        return '<option value="' + r + '">' + r + "</option>";
      })
      .join("");
  };

  window.cncCloseModal = function () {
    var overlay = document.getElementById("cnc_modal_overlay");
    if (overlay) {
      overlay.classList.remove("flex");
      overlay.classList.add("hidden");
    }
  };

  window.cncOpenKpiModal = function () {
    var overlay = document.getElementById("cnc_kpi_modal_overlay");
    if (overlay) {
      overlay.classList.remove("hidden");
      overlay.classList.add("flex");
    }
  };

  window.cncCloseKpiModal = function () {
    var overlay = document.getElementById("cnc_kpi_modal_overlay");
    if (overlay) {
      overlay.classList.remove("flex");
      overlay.classList.add("hidden");
    }
  };

  window.cncStopWork = function (id) {
    var x = state.machines[id];
    if (!x) return;
    var grp = document.getElementById("modal_sel_grp").value;
    var rsn = document.getElementById("modal_sel_rsn").value;
    var op =
      document.getElementById("modal_inp_op").value.trim() ||
      "Operator";
    lastOp = op;
    x.status = "stop";
    x.cur = {
      grp: grp,
      reason: rsn,
      operator: op,
      since: now(),
      repairStart: null,
    };
    saveData();
    window.cncCloseModal();
    renderLive();
  };

  window.cncStartRepair = function (id) {
    var x = state.machines[id];
    if (x && x.cur) {
      x.cur.repairStart = now();
      x.cur.state = "PROGRESS";
      saveData();
      window.cncOpenModal(id);
      renderLive();
    }
  };

  window.cncResumeWork = function (id) {
    var x = state.machines[id];
    if (x && x.cur) {
      var dur = now() - x.cur.since;
      state.stops.unshift({
        wc: x.id,
        grp: x.cur.grp,
        reason: x.cur.reason,
        operator: x.cur.operator,
        start: x.cur.since,
        dur: dur,
        resp: x.cur.repairStart
          ? Math.round((x.cur.repairStart - x.cur.since) / 60000)
          : null,
      });
      x.status = "run";
      x.cur = null;
      saveData();
      window.cncCloseModal();
      renderLive();
    }
  };

  window.cncResetDemo = function () {
    if (
      confirm(
        "Reset seluruh data simulasi CNC Suite ke kondisi awal?",
      )
    ) {
      localStorage.removeItem(STORAGE_KEY);
      state = seedData();
      saveData();
      renderActive();
    }
  };

  window.cncSelectTech = function (idx) {
    activeTechIdx = idx;
    renderTech();
  };

  function initSuite() {
    state = loadData();
    updateHeaderStats();

    var hdrSub = document.getElementById("cnc_hdr_sub");
    if (hdrSub && state && state.machines) {
      var pName =
        window.activePlant === "1000"
          ? "KMI 1"
          : window.activePlant === "3000"
            ? "KMI 3"
            : "KMI 2";
      hdrSub.textContent =
        "Monitoring " +
        state.machines.length +
        " Work Center Machine (" +
        pName +
        ") * " +
        TECHS.length +
        " Maintenance Team Technician";
    }

    // Attach Sub-tab events
    document
      .querySelectorAll(".cnc-tab-btn")
      .forEach(function (b) {
        b.onclick = function () {
          window.cncSwitchView(b.dataset.v);
        };
      });

    window.cncSetFilter = function (fKey) {
      if (curFilter === fKey && fKey !== "all") {
        curFilter = "all";
      } else {
        curFilter = fKey;
      }
      if (curFilter === "all") {
        curQuery = "";
        curMonthFilter = "all";
        var sInp = document.getElementById("cnc_search");
        if (sInp) sInp.value = "";
      }
      document
        .querySelectorAll(".cnc-filter-btn")
        .forEach(function (btn) {
          btn.className =
            btn.dataset.f === curFilter
              ? "cnc-filter-btn whitespace-nowrap px-2.5 py-1 text-xs font-extrabold rounded bg-white text-slate-800 shadow-sm border border-slate-200"
              : "cnc-filter-btn whitespace-nowrap px-2.5 py-1 text-xs font-bold rounded text-slate-600 hover:bg-white/60";
        });
      renderLive();
    };

    // Attach Filter events
    document
      .querySelectorAll(".cnc-filter-btn")
      .forEach(function (b) {
        b.onclick = function () {
          window.cncSetFilter(b.dataset.f);
        };
      });

    // Search input
    var searchInp = document.getElementById("cnc_search");
    if (searchInp) {
      searchInp.oninput = function () {
        curQuery = this.value;
        renderLive();
      };
    }



    // Modal close
    var modalClose = document.getElementById("cnc_modal_close");
    if (modalClose) {
      modalClose.onclick = window.cncCloseModal;
    }
    var modalOverlay = document.getElementById(
      "cnc_modal_overlay",
    );
    if (modalOverlay) {
      modalOverlay.onclick = function (e) {
        if (e.target === this) window.cncCloseModal();
      };
    }

    renderClock();
    setInterval(renderClock, 1000);

    setInterval(function () {
      document
        .querySelectorAll("[data-since]")
        .forEach(function (el) {
          var s = parseInt(el.getAttribute("data-since"), 10);
          if (s) el.textContent = fmtDur(now() - s);
        });
    }, 1000);

    var initSub = "live";
    try {
      var sp = new URLSearchParams(window.location.search);
      var qs = sp.get("subtab");
      var validTabs = ["live", "dt", "perf", "tech", "log", "cat"];
      if (qs && validTabs.indexOf(qs) !== -1) {
        initSub = qs;
      } else {
        var ls = localStorage.getItem("cnc_suite_subtab");
        if (ls && validTabs.indexOf(ls) !== -1) {
          initSub = ls;
        }
      }
    } catch (e) {}

    window.cncSwitchView(initSub);
  }

  if (
    document.readyState === "complete" ||
    document.readyState === "interactive"
  ) {
    setTimeout(initSuite, 10);
  } else {
    document.addEventListener("DOMContentLoaded", initSuite);
  }
})();
