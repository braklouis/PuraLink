// Offline ISO/IEC 18004 QR Code Generator (Byte mode UTF-8, EC Level L, Versions 1-14)
// Zero network calls, zero external dependencies, MV3 CSP-safe.

(function (global) {
  "use strict";

  const GF_EXP = new Uint8Array(512);
  const GF_LOG = new Uint8Array(256);
  (function initGF() {
    let x = 1;
    for (let i = 0; i < 255; i++) {
      GF_EXP[i] = x;
      GF_LOG[x] = i;
      x <<= 1;
      if (x & 0x100) x ^= 0x11d;
    }
    for (let i = 255; i < 512; i++) {
      GF_EXP[i] = GF_EXP[i - 255];
    }
  })();

  function gfMul(a, b) {
    if (a === 0 || b === 0) return 0;
    return GF_EXP[GF_LOG[a] + GF_LOG[b]];
  }

  function rsGeneratorPoly(degree) {
    let poly = new Uint8Array([1]);
    for (let i = 0; i < degree; i++) {
      const next = new Uint8Array(poly.length + 1);
      const factor = GF_EXP[i];
      for (let j = 0; j < poly.length; j++) {
        next[j] ^= poly[j];
        next[j + 1] ^= gfMul(poly[j], factor);
      }
      poly = next;
    }
    return poly;
  }

  function rsEncode(data, ecLen) {
    const gen = rsGeneratorPoly(ecLen);
    const res = new Uint8Array(ecLen);
    for (let i = 0; i < data.length; i++) {
      const factor = data[i] ^ res[0];
      res.copyWithin(0, 1);
      res[ecLen - 1] = 0;
      if (factor !== 0) {
        for (let j = 0; j < ecLen; j++) {
          res[j] ^= gfMul(gen[j + 1], factor);
        }
      }
    }
    return res;
  }

  // [totalCodewords, ecPerBlock, g1Blocks, g1Data, g2Blocks, g2Data] for EC Level L (01)
  const LEVEL_L_TABLE = [
    null,
    [26, 7, 1, 19, 0, 0],     // V1
    [44, 10, 1, 34, 0, 0],    // V2
    [70, 15, 1, 55, 0, 0],    // V3
    [100, 20, 1, 80, 0, 0],   // V4
    [134, 26, 1, 108, 0, 0],  // V5
    [172, 18, 2, 68, 0, 0],   // V6
    [196, 20, 2, 78, 0, 0],   // V7
    [242, 24, 2, 97, 0, 0],   // V8
    [292, 30, 2, 116, 0, 0],  // V9
    [346, 18, 2, 68, 2, 69],  // V10
    [404, 20, 4, 81, 0, 0],   // V11
    [466, 24, 2, 92, 2, 93],  // V12
    [532, 26, 4, 107, 0, 0],  // V13
    [581, 30, 3, 115, 1, 116] // V14
  ];

  const ALIGNMENT_CENTERS = [
    null,
    [],             // V1
    [6, 18],        // V2
    [6, 22],        // V3
    [6, 26],        // V4
    [6, 30],        // V5
    [6, 34],        // V6
    [6, 22, 38],    // V7
    [6, 24, 42],    // V8
    [6, 26, 46],    // V9
    [6, 28, 50],    // V10
    [6, 30, 54],    // V11
    [6, 32, 58],    // V12
    [6, 34, 62],    // V13
    [6, 26, 46, 66] // V14
  ];

  function toUTF8Bytes(str) {
    if (typeof TextEncoder !== "undefined") {
      return new TextEncoder().encode(String(str));
    }
    const utf8 = unescape(encodeURIComponent(String(str)));
    const arr = new Uint8Array(utf8.length);
    for (let i = 0; i < utf8.length; i++) {
      arr[i] = utf8.charCodeAt(i);
    }
    return arr;
  }

  function pickVersion(byteLen) {
    for (let v = 1; v < LEVEL_L_TABLE.length; v++) {
      const entry = LEVEL_L_TABLE[v];
      const totalData = entry[2] * entry[3] + entry[4] * entry[5];
      const ccBits = v <= 9 ? 8 : 16;
      const neededBits = 4 + ccBits + byteLen * 8;
      if (neededBits <= totalData * 8) {
        return v;
      }
    }
    return -1;
  }

  function buildDataCodewords(bytes, version) {
    const entry = LEVEL_L_TABLE[version];
    const totalData = entry[2] * entry[3] + entry[4] * entry[5];
    const totalBits = totalData * 8;
    const ccBits = version <= 9 ? 8 : 16;

    const bits = [];
    function pushBits(val, count) {
      for (let i = count - 1; i >= 0; i--) {
        bits.push((val >>> i) & 1);
      }
    }

    // Mode 0100 = Byte
    pushBits(0b0100, 4);
    pushBits(bytes.length, ccBits);
    for (let i = 0; i < bytes.length; i++) {
      pushBits(bytes[i], 8);
    }

    // Terminator (up to 4 zero bits)
    const terminatorLen = Math.min(4, totalBits - bits.length);
    for (let i = 0; i < terminatorLen; i++) bits.push(0);

    // Pad to byte boundary
    while (bits.length % 8 !== 0) bits.push(0);

    const codewords = new Uint8Array(totalData);
    for (let i = 0; i < bits.length; i += 8) {
      let b = 0;
      for (let j = 0; j < 8; j++) b = (b << 1) | bits[i + j];
      codewords[i >> 3] = b;
    }

    const PAD = [0xec, 0x11];
    let padIdx = 0;
    for (let idx = bits.length >> 3; idx < totalData; idx++) {
      codewords[idx] = PAD[padIdx];
      padIdx ^= 1;
    }

    return codewords;
  }

  function interleaveCodewords(dataCodewords, version) {
    const [totalCodewords, ecPerBlock, g1Blocks, g1Data, g2Blocks, g2Data] = LEVEL_L_TABLE[version];
    const blocks = [];
    let offset = 0;

    for (let i = 0; i < g1Blocks; i++) {
      const slice = dataCodewords.subarray(offset, offset + g1Data);
      offset += g1Data;
      blocks.push({ data: slice, ec: rsEncode(slice, ecPerBlock) });
    }
    for (let i = 0; i < g2Blocks; i++) {
      const slice = dataCodewords.subarray(offset, offset + g2Data);
      offset += g2Data;
      blocks.push({ data: slice, ec: rsEncode(slice, ecPerBlock) });
    }

    const finalCW = new Uint8Array(totalCodewords);
    let pos = 0;
    const maxDataLen = Math.max(g1Data, g2Data);
    for (let i = 0; i < maxDataLen; i++) {
      for (let b = 0; b < blocks.length; b++) {
        if (i < blocks[b].data.length) {
          finalCW[pos++] = blocks[b].data[i];
        }
      }
    }
    for (let i = 0; i < ecPerBlock; i++) {
      for (let b = 0; b < blocks.length; b++) {
        finalCW[pos++] = blocks[b].ec[i];
      }
    }
    return finalCW;
  }

  function bchFormatInfo(maskPattern) {
    // EC Level L = 01
    const data = (1 << 3) | (maskPattern & 7);
    let d = data << 10;
    const poly = 0x537;
    for (let i = 4; i >= 0; i--) {
      if (d & (1 << (i + 10))) {
        d ^= poly << i;
      }
    }
    return ((data << 10) | d) ^ 0x5412;
  }

  function bchVersionInfo(version) {
    let d = version << 12;
    const poly = 0x1f25;
    for (let i = 5; i >= 0; i--) {
      if (d & (1 << (i + 12))) {
        d ^= poly << i;
      }
    }
    return (version << 12) | d;
  }

  function setupFunctionPatterns(version) {
    const size = version * 4 + 17;
    const modules = new Uint8Array(size * size);
    const isFunc = new Uint8Array(size * size);

    function setFunc(r, c, dark) {
      if (r < 0 || r >= size || c < 0 || c >= size) return;
      const idx = r * size + c;
      modules[idx] = dark ? 1 : 0;
      isFunc[idx] = 1;
    }

    function placeFinder(row, col) {
      for (let dr = -1; dr <= 7; dr++) {
        for (let dc = -1; dc <= 7; dc++) {
          const r = row + dr;
          const c = col + dc;
          if (r < 0 || r >= size || c < 0 || c >= size) continue;
          const inCore = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
          let dark = false;
          if (inCore) {
            if (dr === 0 || dr === 6 || dc === 0 || dc === 6) dark = true;
            else if (dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4) dark = true;
          }
          setFunc(r, c, dark);
        }
      }
    }

    placeFinder(0, 0);
    placeFinder(0, size - 7);
    placeFinder(size - 7, 0);

    // Timing patterns
    for (let i = 8; i < size - 8; i++) {
      const dark = (i & 1) === 0;
      setFunc(6, i, dark);
      setFunc(i, 6, dark);
    }

    // Dark module
    setFunc(4 * version + 9, 8, true);

    // Alignment patterns
    const centers = ALIGNMENT_CENTERS[version];
    for (let i = 0; i < centers.length; i++) {
      for (let j = 0; j < centers.length; j++) {
        const cr = centers[i];
        const cc = centers[j];
        // Skip overlap with finders
        if ((cr <= 8 && cc <= 8) || (cr <= 8 && cc >= size - 8) || (cr >= size - 8 && cc <= 8)) {
          continue;
        }
        for (let dr = -2; dr <= 2; dr++) {
          for (let dc = -2; dc <= 2; dc++) {
            const dist = Math.max(Math.abs(dr), Math.abs(dc));
            setFunc(cr + dr, cc + dc, dist === 2 || dist === 0);
          }
        }
      }
    }

    // Reserve format info cells (values filled per mask later)
    for (let i = 0; i <= 8; i++) {
      if (i !== 6) {
        setFunc(8, i, false);
        setFunc(i, 8, false);
      }
    }
    for (let i = 0; i < 8; i++) {
      setFunc(8, size - 1 - i, false);
      if (i < 7) {
        setFunc(size - 1 - i, 8, false);
      }
    }

    // Version info for V7+
    if (version >= 7) {
      const vinfo = bchVersionInfo(version);
      for (let i = 0; i < 6; i++) {
        for (let j = 0; j < 3; j++) {
          const bit = ((vinfo >>> (i * 3 + j)) & 1) === 1;
          setFunc(i, size - 11 + j, bit);
          setFunc(size - 11 + j, i, bit);
        }
      }
    }

    return { size, modules, isFunc };
  }

  function applyFormatInfo(modules, size, maskPattern) {
    const fmt = bchFormatInfo(maskPattern);
    for (let i = 0; i <= 5; i++) {
      const bit = (fmt >>> i) & 1;
      modules[8 * size + i] = bit;
    }
    modules[8 * size + 7] = (fmt >>> 6) & 1;
    modules[8 * size + 8] = (fmt >>> 7) & 1;
    modules[7 * size + 8] = (fmt >>> 8) & 1;
    for (let i = 9; i < 15; i++) {
      modules[(14 - i) * size + 8] = (fmt >>> i) & 1;
    }

    for (let i = 0; i < 8; i++) {
      const bit = (fmt >>> i) & 1;
      modules[8 * size + (size - 1 - i)] = bit;
    }
    for (let i = 8; i < 15; i++) {
      const bit = (fmt >>> i) & 1;
      modules[(size - 15 + i) * size + 8] = bit;
    }
  }

  function maskBit(mask, r, c) {
    switch (mask) {
      case 0: return ((r + c) & 1) === 0;
      case 1: return (r & 1) === 0;
      case 2: return c % 3 === 0;
      case 3: return (r + c) % 3 === 0;
      case 4: return (((r >> 1) + ((c / 3) | 0)) & 1) === 0;
      case 5: return ((r * c) % 2 + (r * c) % 3) === 0;
      case 6: return (((r * c) % 2 + (r * c) % 3) & 1) === 0;
      case 7: return ((((r + c) % 2) + ((r * c) % 3)) & 1) === 0;
      default: return false;
    }
  }

  function placeData(modules, isFunc, size, finalCodewords, maskPattern) {
    const totalBits = finalCodewords.length * 8;
    let bitIndex = 0;
    let dirUp = true;

    for (let right = size - 1; right >= 1; right -= 2) {
      if (right === 6) right = 5;
      for (let vert = 0; vert < size; vert++) {
        const r = dirUp ? size - 1 - vert : vert;
        for (let step = 0; step < 2; step++) {
          const c = right - step;
          const idx = r * size + c;
          if (isFunc[idx]) continue;
          let bit = 0;
          if (bitIndex < totalBits) {
            bit = (finalCodewords[bitIndex >> 3] >>> (7 - (bitIndex & 7))) & 1;
            bitIndex++;
          }
          if (maskBit(maskPattern, r, c)) bit ^= 1;
          modules[idx] = bit;
        }
      }
      dirUp = !dirUp;
    }
  }

  function computePenalty(modules, size) {
    let penalty = 0;

    // Rule 1: 5+ consecutive same-color modules in row/col
    for (let r = 0; r < size; r++) {
      let runColor = modules[r * size];
      let runLen = 1;
      for (let c = 1; c < size; c++) {
        const val = modules[r * size + c];
        if (val === runColor) {
          runLen++;
        } else {
          if (runLen >= 5) penalty += 3 + (runLen - 5);
          runColor = val;
          runLen = 1;
        }
      }
      if (runLen >= 5) penalty += 3 + (runLen - 5);
    }

    for (let c = 0; c < size; c++) {
      let runColor = modules[c];
      let runLen = 1;
      for (let r = 1; r < size; r++) {
        const val = modules[r * size + c];
        if (val === runColor) {
          runLen++;
        } else {
          if (runLen >= 5) penalty += 3 + (runLen - 5);
          runColor = val;
          runLen = 1;
        }
      }
      if (runLen >= 5) penalty += 3 + (runLen - 5);
    }

    // Rule 2: 2x2 blocks
    for (let r = 0; r < size - 1; r++) {
      for (let c = 0; c < size - 1; c++) {
        const v = modules[r * size + c];
        if (
          v === modules[r * size + c + 1] &&
          v === modules[(r + 1) * size + c] &&
          v === modules[(r + 1) * size + c + 1]
        ) {
          penalty += 3;
        }
      }
    }

    // Rule 3: 1:1:3:1:1 pattern with 4 light modules on either side
    function checkFinderRun(arr) {
      let count = 0;
      for (let i = 0; i <= arr.length - 11; i++) {
        // 10111010000
        if (
          arr[i] === 1 && arr[i + 1] === 0 && arr[i + 2] === 1 &&
          arr[i + 3] === 1 && arr[i + 4] === 1 && arr[i + 5] === 0 &&
          arr[i + 6] === 1 && arr[i + 7] === 0 && arr[i + 8] === 0 &&
          arr[i + 9] === 0 && arr[i + 10] === 0
        ) {
          count += 40;
        }
        // 00001011101
        if (
          arr[i] === 0 && arr[i + 1] === 0 && arr[i + 2] === 0 &&
          arr[i + 3] === 0 && arr[i + 4] === 1 && arr[i + 5] === 0 &&
          arr[i + 6] === 1 && arr[i + 7] === 1 && arr[i + 8] === 1 &&
          arr[i + 9] === 0 && arr[i + 10] === 1
        ) {
          count += 40;
        }
      }
      return count;
    }

    const line = new Uint8Array(size);
    for (let r = 0; r < size; r++) {
      for (let c = 0; c < size; c++) line[c] = modules[r * size + c];
      penalty += checkFinderRun(line);
    }
    for (let c = 0; c < size; c++) {
      for (let r = 0; r < size; r++) line[r] = modules[r * size + c];
      penalty += checkFinderRun(line);
    }

    // Rule 4: dark ratio balance
    let darkCount = 0;
    for (let i = 0; i < modules.length; i++) {
      if (modules[i]) darkCount++;
    }
    const pct = (darkCount * 100) / modules.length;
    const prev5 = Math.floor(Math.abs(pct - 50) / 5);
    penalty += prev5 * 10;

    return penalty;
  }

  function encodeMatrix(text) {
    const str = String(text || "");
    if (!str) return null;
    const bytes = toUTF8Bytes(str);
    const version = pickVersion(bytes.length);
    if (version < 1) return null;

    const dataCW = buildDataCodewords(bytes, version);
    const finalCW = interleaveCodewords(dataCW, version);
    const base = setupFunctionPatterns(version);
    const size = base.size;

    let bestPenalty = Infinity;
    let bestModules = null;

    for (let mask = 0; mask < 8; mask++) {
      const candidate = new Uint8Array(base.modules);
      placeData(candidate, base.isFunc, size, finalCW, mask);
      applyFormatInfo(candidate, size, mask);
      const p = computePenalty(candidate, size);
      if (p < bestPenalty) {
        bestPenalty = p;
        bestModules = candidate;
      }
    }

    const rows = [];
    for (let r = 0; r < size; r++) {
      const row = new Array(size);
      for (let c = 0; c < size; c++) {
        row[c] = bestModules[r * size + c] === 1;
      }
      rows.push(row);
    }

    return {
      version,
      size,
      modules: rows,
    };
  }

  function drawToCanvas(canvas, text, opts = {}) {
    if (!canvas || typeof canvas.getContext !== "function") return false;
    const encoded = encodeMatrix(text);
    const quietZone = typeof opts.quietZone === "number" ? opts.quietZone : 3;
    const targetSize = typeof opts.size === "number" ? opts.size : 168;
    const dark = opts.dark || "#111111";
    const light = opts.light || "#ffffff";

    if (!encoded) {
      const ctx = canvas.getContext("2d");
      if (ctx) {
        ctx.fillStyle = light;
        ctx.fillRect(0, 0, canvas.width, canvas.height);
      }
      return false;
    }

    const totalModules = encoded.size + quietZone * 2;
    const scale = Math.max(2, Math.floor(targetSize / totalModules));
    const pixelSize = totalModules * scale;

    canvas.width = pixelSize;
    canvas.height = pixelSize;

    const ctx = canvas.getContext("2d");
    if (!ctx) return false;
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = light;
    ctx.fillRect(0, 0, pixelSize, pixelSize);

    ctx.fillStyle = dark;
    for (let r = 0; r < encoded.size; r++) {
      const row = encoded.modules[r];
      for (let c = 0; c < encoded.size; c++) {
        if (row[c]) {
          ctx.fillRect((c + quietZone) * scale, (r + quietZone) * scale, scale, scale);
        }
      }
    }
    return true;
  }

  global.CleanLinkQR = {
    encodeMatrix,
    drawToCanvas,
  };
})(typeof globalThis !== "undefined" ? globalThis : self);
