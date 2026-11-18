function test() { var window = {}, K1_OFFICIALS = [], K2_OFFICIALS = [], matchK1Tech = function(){}, matchK2Tech = function(){}, TECHS = [];   if (!window.activePlant || window.activePlant === "") {
    window.activePlant = '"1000"';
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
        mnt: sMnt,
      };
    });
  }

}