// Draws the dashboard from DATA, which sql/dashboard_data.sql writes to data.js.

const STATES = {
  AC: 'Acre', AL: 'Alagoas', AM: 'Amazonas', AP: 'Amapá', BA: 'Bahia', CE: 'Ceará',
  DF: 'Distrito Federal', ES: 'Espírito Santo', GO: 'Goiás', MA: 'Maranhão', MG: 'Minas Gerais',
  MS: 'Mato Grosso do Sul', MT: 'Mato Grosso', PA: 'Pará', PB: 'Paraíba', PE: 'Pernambuco',
  PI: 'Piauí', PR: 'Paraná', RJ: 'Rio de Janeiro', RN: 'Rio Grande do Norte', RO: 'Rondônia',
  RR: 'Roraima', RS: 'Rio Grande do Sul', SC: 'Santa Catarina', SE: 'Sergipe', SP: 'São Paulo',
  TO: 'Tocantins',
};

// Row and column of each state on the tile map.
const TILES = {
  RR: [1, 2], AP: [1, 4],
  AM: [2, 2], PA: [2, 3], MA: [2, 4], CE: [2, 5], RN: [2, 6],
  AC: [3, 1], RO: [3, 2], TO: [3, 3], PI: [3, 4], PE: [3, 5], PB: [3, 6],
  MT: [4, 2], GO: [4, 3], BA: [4, 4], SE: [4, 5], AL: [4, 6],
  MS: [5, 2], DF: [5, 3], MG: [5, 4], ES: [5, 5],
  PR: [6, 2], SP: [6, 3], RJ: [6, 4],
  SC: [7, 3], RS: [8, 3],
};

const LATENESS = ['8+ days early', '1-7 days early', 'On the day', '1-3 days late', '4-7 days late', '8+ days late'];

// Give the columns of each data row a name.
const months = DATA.months.map(([state, month, orders, late, sellerOnTime, starsSum, oneStar, oneStarLate]) =>
  ({ state, month, orders, late, sellerOnTime, oneStar, oneStarLate }));
const lateness = DATA.lateness.map(([state, band, orders, stars]) => ({ state, band, orders, stars }));
const timing = DATA.timing.map(([state, beforeArrival, orders, stars]) => ({ state, beforeArrival, orders, stars }));
const daysLate = DATA.days_late.map(([state, days, orders]) => ({ state, days, orders }));

let selected = 'all';

// ---- small helpers ----

const $ = (id) => document.getElementById(id);
const sum = (rows, column) => rows.reduce((total, row) => total + row[column], 0);
const percent = (part, whole, digits = 1) => (whole ? ((100 * part) / whole).toFixed(digits) + '%' : 'n/a');
const inState = (rows) => (selected === 'all' ? rows : rows.filter((row) => row.state === selected));
const monthName = (month) =>
  new Date(month + '-15T12:00').toLocaleDateString('en-US', { month: 'short', year: 'numeric' });

function element(tag, className, ...children) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  node.append(...children);
  return node;
}

function showTip(text, event) {
  const tip = $('tip');
  tip.textContent = text;
  tip.style.opacity = 1;
  tip.style.left = Math.min(event.clientX + 14, innerWidth - tip.offsetWidth - 8) + 'px';
  tip.style.top = Math.max(8, event.clientY - tip.offsetHeight - 12) + 'px';
}
const hideTip = () => ($('tip').style.opacity = 0);

function addTip(node, text) {
  node.onpointermove = (event) => showTip(text, event);
  node.onpointerleave = hideTip;
}

// A large number with a line of text under it.
const figure = (value, text) => element('div', '', element('div', 'big', value), element('span', '', text));

// ---- headline, trend chart and figures ----

let points = [];

function drawHeadline() {
  const rows = inState(months);
  const where = selected === 'all' ? '' : STATES[selected] + ': ';
  const latePct = percent(sum(rows, 'late'), sum(rows, 'orders'), 0);
  const oneStarPct = percent(sum(rows, 'oneStarLate'), sum(rows, 'oneStar'), 0);
  $('title').textContent = `${where}${latePct} of orders arrive late. They get ${oneStarPct} of the one-star reviews.`;
}

function drawTrend() {
  const svg = $('trend');
  const width = svg.clientWidth;
  const height = svg.clientHeight;
  const rows = inState(months);

  // 2016 has too few orders to plot.
  const allMonths = [...new Set(months.map((row) => row.month))].filter((month) => month >= '2017-01').sort();
  points = allMonths.map((month, i) => {
    const inMonth = rows.filter((row) => row.month === month);
    const orders = sum(inMonth, 'orders');
    const late = sum(inMonth, 'late');
    return { month, orders, late, rate: orders >= 20 ? late / orders : null, x: (i * width) / (allMonths.length - 1) };
  });

  const top = Math.max(0.2, ...points.map((p) => p.rate || 0)) * 1.18;
  const y = (rate) => height - (rate / top) * height;

  // Months without a rate split the area into separate shapes.
  const areas = [[]];
  for (const point of points) {
    if (point.rate === null) areas.push([]);
    else areas.at(-1).push(point);
  }
  let drawing = areas
    .filter((area) => area.length)
    .map((area) => {
      const line = area.map((p) => `L${p.x} ${y(p.rate)}`).join('');
      return `<path fill="var(--hot)" d="M${area[0].x} ${height}${line}L${area.at(-1).x} ${height}Z"/>`;
    })
    .join('');

  const step = top > 0.45 ? 0.2 : top > 0.3 ? 0.1 : 0.05;
  for (let rate = step; rate < top; rate += step) {
    drawing += `
      <line x1="0" x2="${width}" y1="${y(rate)}" y2="${y(rate)}" stroke="var(--ink)" stroke-opacity=".13"/>
      <text x="16" y="${y(rate) - 5}" fill="var(--mute)" font-size="13">${Math.round(rate * 100)}%</text>`;
  }

  const labelEvery = width < 700 ? 6 : 3;
  points.forEach((p, i) => {
    if (i % labelEvery || p.x <= 40 || p.x >= width - 40) return;
    drawing += `<text x="${p.x}" y="${height - 10}" text-anchor="middle" font-size="13" font-weight="600"
      fill="#160500">${monthName(p.month)}</text>`;
  });

  const peak = points.reduce((best, p) => (p.rate > best.rate ? p : best));
  if (peak.rate) {
    drawing += `<text x="${Math.max(16, Math.min(width - 16, peak.x))}" y="${y(peak.rate) - 9}"
      text-anchor="${peak.x > width * 0.6 ? 'end' : 'start'}" font-weight="600" font-size="16"
      fill="var(--ink)">${monthName(peak.month)}, ${percent(peak.late, peak.orders)}</text>`;
  }

  svg.innerHTML =
    drawing + `<line id="cross" y1="0" y2="${height}" stroke="var(--ink)" stroke-width="1.5" visibility="hidden"/>`;
}

$('trend').onpointermove = (event) => {
  const distance = (p) => Math.abs(p.x - event.clientX);
  const nearest = points.reduce((best, p) => (distance(p) < distance(best) ? p : best));
  const line = $('cross');
  line.setAttribute('x1', nearest.x);
  line.setAttribute('x2', nearest.x);
  line.setAttribute('visibility', 'visible');
  const rate = nearest.rate === null ? 'Fewer than 20 orders' : percent(nearest.late, nearest.orders) + ' late';
  const counts = `${nearest.late.toLocaleString()} of ${nearest.orders.toLocaleString()} orders`;
  showTip(`${monthName(nearest.month)}\n${rate}\n${counts}`, event);
};
$('trend').onpointerleave = () => {
  $('cross').setAttribute('visibility', 'hidden');
  hideTip();
};

function drawFigures() {
  const rows = inState(months);
  const orders = sum(rows, 'orders');
  const late = sum(rows, 'late');
  $('figs').replaceChildren(
    figure(orders.toLocaleString(), 'delivered orders'),
    figure(percent(late, orders), 'arrived after the promised date'),
    figure(percent(sum(rows, 'oneStarLate'), sum(rows, 'oneStar'), 0), 'of one-star reviews are for late orders'),
    figure(percent(sum(rows, 'sellerOnTime'), late, 0), 'of late orders were handed to the carrier on time'),
  );
}

// ---- tile map ----

function drawMap() {
  const buttons = Object.entries(TILES).map(([state, [row, column]]) => {
    const rows = months.filter((r) => r.state === state);
    const orders = sum(rows, 'orders');
    const late = sum(rows, 'late');
    const rate = late / orders;

    const button = element('button', '', state, element('small', '', Math.round(rate * 100) + '%'));
    button.style.gridArea = `${row} / ${column}`;
    button.style.background = rate < 0.05 ? '#ffe1d8' : rate < 0.1 ? '#ffab91' : '#ff4a1c';
    button.setAttribute('aria-pressed', state === selected);
    button.setAttribute('aria-label', `${STATES[state]}, ${percent(late, orders)} late`);
    addTip(button, `${STATES[state]}\n${percent(late, orders)} late\n${orders.toLocaleString()} orders`);
    button.onclick = () => select(selected === state ? 'all' : state);
    return button;
  });
  $('map').replaceChildren(...buttons);
}

// ---- reviews ----

function drawReviews() {
  $('where1').textContent = selected === 'all' ? '' : STATES[selected] + ' only.';

  const bars = LATENESS.map((name, band) => {
    const rows = inState(lateness).filter((row) => row.band === band);
    const orders = sum(rows, 'orders');
    const average = orders ? sum(rows, 'stars') / orders : 0;
    const fill = element('i');
    fill.style.width = (average / 5) * 100 + '%';
    const bar = element('div', band > 2 ? 'row late' : 'row',
      element('span', '', name),
      element('div', '', fill),
      element('b', '', orders ? average.toFixed(1) : 'n/a'));
    addTip(bar, `${name}\n${orders.toLocaleString()} orders`);
    return bar;
  });
  $('bands').replaceChildren(...bars);

  const late = inState(timing);
  const before = late.filter((row) => row.beforeArrival);
  const after = late.filter((row) => !row.beforeArrival);
  const average = (rows) => (rows.length ? (sum(rows, 'stars') / sum(rows, 'orders')).toFixed(1) : 'n/a');
  const share = percent(sum(before, 'orders'), sum(late, 'orders'), 0);
  $('timing').replaceChildren(
    figure(average(before), `when the customer reviewed a late order before it arrived (${share} of late orders)`),
    figure(average(after), 'when they reviewed it after it arrived'),
  );
}

// ---- slider: what if the promised date were later? ----

function drawPromise() {
  const extraDays = +$('later').value;
  const rows = inState(daysLate);
  const orders = sum(inState(months), 'orders');
  const late = sum(rows, 'orders');
  const saved = sum(rows.filter((row) => row.days <= extraDays), 'orders');

  $('days').textContent = extraDays === 1 ? '1 day' : extraDays + ' days';
  $('where2').textContent = selected === 'all' ? 'every state' : STATES[selected];
  $('saved').textContent = saved.toLocaleString();
  $('savedtext').textContent =
    `fewer late orders, out of ${late.toLocaleString()}. ` +
    `The late rate goes from ${percent(late, orders)} to ${percent(late - saved, orders)}.`;
}

// ---- seller table ----

const text = (value) => value;
const whole = (value) => value.toLocaleString();
const oneDecimal = (value) => value.toFixed(1);

const COLUMNS = [
  { key: 'seller', title: 'Seller', format: text, firstSort: 1 },
  { key: 'state', title: 'State', format: text, firstSort: 1 },
  { key: 'orders', title: 'Orders', format: whole, firstSort: -1 },
  { key: 'late', title: 'Late', format: whole, firstSort: -1 },
  { key: 'expected', title: 'Expected late', format: oneDecimal, firstSort: -1 },
  { key: 'extra', title: 'Extra late', format: oneDecimal, firstSort: -1 },
  { key: 'missed', title: 'Missed handover deadline', format: (value) => value.toFixed(1) + '%', firstSort: -1 },
  { key: 'score', title: 'Review score', format: (value) => value.toFixed(2), firstSort: 1 },
];

const sellers = DATA.sellers.map(([seller, state, orders, late, expected, missed, score]) =>
  ({ seller, state, orders, late, expected, extra: late - expected, missed, score }));
const mostExtra = Math.max(...sellers.map((s) => s.extra));

let sortKey = 'extra';
let direction = -1; // 1 is lowest first

function drawTable() {
  const headers = COLUMNS.map((column) => {
    const button = element('button', '', column.title);
    button.onclick = () => {
      direction = column.key === sortKey ? -direction : column.firstSort;
      sortKey = column.key;
      drawTable();
    };
    const header = element('th', '', button);
    if (column.key === sortKey) header.setAttribute('aria-sort', direction > 0 ? 'ascending' : 'descending');
    return header;
  });
  $('sellers').tHead.rows[0].replaceChildren(...headers);

  const compare = (a, b) => (a[sortKey] > b[sortKey] ? direction : a[sortKey] < b[sortKey] ? -direction : 0);
  const rows = [...sellers].sort(compare).slice(0, 15).map((seller) => {
    const cells = COLUMNS.map(({ key, format }) => element('td', key === 'extra' ? 'x' : '', format(seller[key])));
    if (seller.extra > 0) {
      const bar = element('i');
      bar.style.width = (seller.extra / mostExtra) * 70 + 'px';
      cells[COLUMNS.findIndex((column) => column.key === 'extra')].prepend(bar);
    }
    return element('tr', '', ...cells);
  });
  $('sellers').tBodies[0].replaceChildren(...rows);
}

// ---- start ----

function select(state) {
  selected = state;
  $('state').value = state;
  drawHeadline();
  drawTrend();
  drawFigures();
  drawMap();
  drawReviews();
  drawPromise();
}

const byName = Object.keys(STATES).sort((a, b) => STATES[a].localeCompare(STATES[b]));
$('state').append(new Option('All of Brazil', 'all'), ...byName.map((state) => new Option(STATES[state], state)));
$('state').onchange = () => select($('state').value);
$('later').oninput = drawPromise;

select('all');
drawTable();
new ResizeObserver(drawTrend).observe($('trend'));
