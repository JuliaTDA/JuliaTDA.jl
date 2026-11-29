"use strict";

const byId = (id) => document.getElementById(id);

function line(ctx, points, color, width = 1) {
    if (points.length < 2) return;
    ctx.beginPath();
    ctx.moveTo(...points[0]);
    for (const point of points.slice(1)) ctx.lineTo(...point);
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.stroke();
}

function dot(ctx, [x, y], radius, fill, stroke) {
    ctx.beginPath();
    ctx.arc(x, y, radius, 0, 2 * Math.PI);
    ctx.fillStyle = fill;
    ctx.fill();
    if (stroke) {
        ctx.strokeStyle = stroke;
        ctx.lineWidth = 2.5;
        ctx.stroke();
    }
}

// Fit both axes with a common scale so a graph's layout keeps its proportions.
function frame(points, width, height, inset, fixedBounds) {
    const xs = points.map(([x]) => x);
    const ys = points.map(([, y]) => y);
    const [left, right, low, high] = fixedBounds ??
        [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
    const scale = Math.min(
        (width - 2 * inset) / Math.max(right - left, 1e-12),
        (height - 2 * inset) / Math.max(high - low, 1e-12)
    );
    return points.map(([x, y]) => [
        width / 2 + (x - (left + right) / 2) * scale,
        height / 2 - (y - (low + high) / 2) * scale,
    ]);
}

function pointer(canvas, event) {
    const bounds = canvas.getBoundingClientRect();
    return [
        (event.clientX - bounds.left) * canvas.width / bounds.width,
        (event.clientY - bounds.top) * canvas.height / bounds.height,
    ];
}

function option(value, label) {
    const el = document.createElement("option");
    el.value = value;
    el.textContent = label;
    return el;
}

function histogram(values, low, high, bins) {
    const counts = Array(bins).fill(0);
    const range = high - low || 1;
    for (const value of values) {
        const i = Math.floor((value - low) / range * bins);
        counts[Math.max(0, Math.min(bins - 1, i))]++;
    }
    return counts;
}

function text(ctx, label, x, y, color = "#594767", align = "left") {
    ctx.font = "17px system-ui";
    ctx.fillStyle = color;
    ctx.textAlign = align;
    ctx.fillText(label, x, y);
}

function renderM87(data) {
    const canvas = byId("mask");
    const ctx = canvas.getContext("2d");
    const image = ctx.createImageData(data.width, data.height);
    const gray = Uint8Array.from(atob(data.brightness), (char) => char.charCodeAt(0));
    const slider = byId("brightness");
    const play = byId("play");
    const output = byId("brightness-value");
    const message = byId("m87-state");
    const bar = byId("ring-bar");
    const cursor = byId("ring-cursor");
    const percent = (brightness) => (255 - brightness) / 255 * 100;
    let animation;
    let phase;
    bar.style.left = percent(data.birth) + "%";
    bar.style.width = (percent(data.death) - percent(data.birth)) + "%";
    byId("ring-lifetime").textContent = `${data.birth} to ${data.death}`;
    slider.value = 255 - Math.round(data.birth * 0.65 + data.death * 0.35);

    function draw() {
        const threshold = 255 - Number(slider.value);
        const currentPhase = threshold > data.birth ? 0 : threshold > data.death ? 1 : 2;
        const ringAlive = currentPhase === 1;
        output.value = `${threshold} / 255`;
        slider.setAttribute("aria-valuetext", `${threshold} out of 255 minimum brightness`);
        cursor.style.left = percent(threshold) + "%";
        bar.classList.toggle("active", ringAlive);

        if (phase !== currentPhase) {
            phase = currentPhase;
            message.textContent = [
                "Before birth · the bright arc is still open.",
                "Ring alive · the cyan cycle encloses a dark region.",
                "After death · the dark center has filled in.",
            ][phase];
        }

        for (let i = 0; i < gray.length; i++) {
            const brightness = gray[i];
            const p = i * 4;
            if (brightness >= threshold) {
                image.data[p] = 103 + 0.59 * brightness;
                image.data[p + 1] = 58 + 0.62 * brightness;
                image.data[p + 2] = 91 + 0.36 * brightness;
            } else {
                image.data[p] = 16;
                image.data[p + 1] = 13;
                image.data[p + 2] = 26;
            }
            image.data[p + 3] = 255;
        }
        ctx.putImageData(image, 0, 0);

        if (ringAlive) {
            ctx.beginPath();
            for (const [a, b] of data.cycle) {
                ctx.moveTo(...a);
                ctx.lineTo(...b);
            }
            ctx.lineCap = "round";
            ctx.strokeStyle = "#120522";
            ctx.lineWidth = 3.7;
            ctx.stroke();
            ctx.strokeStyle = "#b9f9f1";
            ctx.lineWidth = 1.55;
            ctx.stroke();
        }
    }

    function pause() {
        cancelAnimationFrame(animation);
        animation = undefined;
        play.textContent = "Play sweep";
    }

    slider.addEventListener("input", () => {
        pause();
        draw();
    });
    bar.addEventListener("click", () => {
        pause();
        slider.value = 255 - Math.round((data.birth + data.death) / 2);
        draw();
    });
    play.addEventListener("click", () => {
        if (animation !== undefined) {
            pause();
            return;
        }
        // Spend more frames where the long interval is born and dies.
        const stops = [0, 255 - data.birth, 255 - data.death, 255];
        const duration = 7500;
        const started = performance.now();
        play.textContent = "Pause sweep";
        function step(time) {
            const progress = Math.min((time - started) / duration, 1) * 3;
            const segment = Math.min(2, Math.floor(progress));
            slider.value = Math.round(stops[segment] +
                (progress - segment) * (stops[segment + 1] - stops[segment]));
            draw();
            if (progress < 3) animation = requestAnimationFrame(step);
            else pause();
        }
        animation = requestAnimationFrame(step);
    });
    draw();
}

function renderSoccer(data) {
    const canvas = byId("soccer-graph");
    const ctx = canvas.getContext("2d");
    const input = byId("player-search");
    const select = byId("soccer-color");
    const results = byId("player-results");
    const status = byId("soccer-player");
    const positions = frame(data.nodes.map((node) => node.xy), canvas.width, canvas.height, 35);
    const nodeSelect = byId("soccer-node");
    const projection = byId("soccer-projection");
    const distribution = byId("soccer-distribution");
    const projectionCtx = projection.getContext("2d");
    const distributionCtx = distribution.getContext("2d");
    const projected = frame(data.projection, projection.width, projection.height, 14);
    const perMetric = [0, 1, 2].map((metric) => data.profiles.map((profile) => profile[metric]));
    const metrics = ["Scoring", "Playmaking", "Defending"];
    const groupSize = (n) => `${n} ${n === 1 ? "player" : "players"}`;
    nodeSelect.replaceChildren(...data.nodes.map((node, i) => option(i, `Node ${i + 1} · ${groupSize(node.rows.length)}`)));
    const normalize = (name) => name.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase();
    const labels = data.players.map(([name, club]) => `${name} · ${club}`);
    const searchable = labels.map(normalize);
    let selected = data.players.findIndex(([name]) => name === "Lionel Messi");
    let matches = [];

    function drawInspector() {
        const i = Number(nodeSelect.value);
        const node = data.nodes[i];
        const metric = Number(select.value);
        const members = new Set(node.rows.map((id) => id - 1));
        byId("soccer-node-state").textContent = `Node ${i + 1} · ${groupSize(node.rows.length)} · ${metrics[metric]} mean ${node.scores[metric].toFixed(2)} SD from full sample`;
        projectionCtx.clearRect(0, 0, projection.width, projection.height);
        for (const point of projected) dot(projectionCtx, point, 1.6, "#aa98ba82");
        for (const id of members) dot(projectionCtx, projected[id], 3.2, "#6e409f");
        dot(projectionCtx, projected[selected], 4.6, "#aa4b5c", "#35214a");

        const values = perMetric[metric];
        const low = Math.min(...values);
        const high = Math.max(...values);
        const bins = 15;
        const baseline = histogram(values, low, high, bins).map((count) => count / values.length);
        const subset = histogram(node.rows.map((id) => values[id - 1]), low, high, bins)
            .map((count) => count / node.rows.length);
        const peak = Math.max(...baseline, ...subset);
        const left = 26;
        const bottom = distribution.height - 34;
        const step = (distribution.width - 2 * left) / bins;
        distributionCtx.clearRect(0, 0, distribution.width, distribution.height);
        for (const [counts, color, inset] of [[baseline, "#c9b9d7", 1], [subset, "#6e409f", 4]]) {
            distributionCtx.fillStyle = color;
            counts.forEach((count, bin) => {
                const height = count / peak * (bottom - 38);
                distributionCtx.fillRect(left + bin * step + inset, bottom - height, step - 2 * inset, height);
            });
        }
        line(distributionCtx, [[left, bottom], [distribution.width - left, bottom]], "#9c88ab");
        text(distributionCtx, low.toFixed(1), left, bottom + 23);
        text(distributionCtx, "Standard deviations", distribution.width / 2, bottom + 23, "#594767", "center");
        text(distributionCtx, high.toFixed(1), distribution.width - left, bottom + 23, "#594767", "right");
        text(distributionCtx, "Selected node", left, 25, "#6e409f");
        text(distributionCtx, "Full sample", distribution.width - left, 25, "#675476", "right");
        byId("soccer-distribution-label").textContent = `${metrics[metric]} distribution`;

        const list = node.rows.map((id) => labels[id - 1]).sort((a, b) => a.localeCompare(b));
        byId("soccer-members").replaceChildren(...list.map((label) => {
            const item = document.createElement("li");
            item.textContent = label;
            return item;
        }));
    }

    function draw() {
        ctx.clearRect(0, 0, canvas.width, canvas.height);
        const inspected = Number(nodeSelect.value);
        const selectedNodes = data.nodes.map((node) => node.rows.includes(selected + 1));
        const groupmates = new Map();
        for (const [i, j] of data.edges) {
            line(ctx, [positions[i - 1], positions[j - 1]], "#aa98ba", 1.1);
        }
        for (const [i, node] of data.nodes.entries()) {
            const score = Math.max(-2.2, Math.min(node.scores[Number(select.value)], 2.2));
            const color = score < 0 ? "#426e9b" : "#a64d57";
            const fill = `color-mix(in srgb, ${color} ${Math.abs(score) / 2.2 * 100}%, #ece3f4)`;
            const radius = 4 + Math.sqrt(node.rows.length) * 0.62;
            dot(ctx, positions[i], radius, fill, "#796789");
            if (selectedNodes[i]) {
                for (const j of node.rows) {
                    if (j !== selected + 1) groupmates.set(j, (groupmates.get(j) ?? 0) + 1);
                }
            }
        }
        for (const [i, highlighted] of selectedNodes.entries()) {
            if (!highlighted) continue;
            const [x, y] = positions[i];
            ctx.beginPath();
            ctx.arc(x, y, 8 + Math.sqrt(data.nodes[i].rows.length) * 0.62, 0, 2 * Math.PI);
            ctx.strokeStyle = "#331867";
            ctx.lineWidth = 3;
            ctx.stroke();
        }
        dot(ctx, positions[inspected], 4.5, "#f2a86a", "#492c63");
        drawInspector();
        const count = selectedNodes.filter(Boolean).length;
        const closest = [...groupmates].sort((a, b) => b[1] - a[1] ||
            labels[a[0] - 1].localeCompare(labels[b[0] - 1]))
            .slice(0, 3).map(([id]) => data.players[id - 1][0]);
        status.textContent = `${labels[selected]} appears in ${count} ${count === 1 ? "group" : "groups"} with ${groupmates.size} other players.` +
            (closest.length ? ` Shared groups include ${closest.join(", ")}.` : "");
    }

    function choose(id) {
        selected = id;
        input.value = data.players[id][0];
        const containing = data.nodes.findIndex((node) => node.rows.includes(id + 1));
        if (containing >= 0) nodeSelect.value = containing;
        results.hidden = true;
        matches = [];
        draw();
    }

    input.addEventListener("input", () => {
        const query = normalize(input.value.trim());
        results.replaceChildren();
        matches = query ? searchable.flatMap((label, id) => label.includes(query) ? [id] : []).slice(0, 8) : [];
        results.hidden = !query;
        if (query && !matches.length) {
            const empty = document.createElement("p");
            empty.textContent = "No matching players.";
            results.append(empty);
        }
        for (const id of matches) {
            const option = document.createElement("button");
            option.type = "button";
            option.textContent = labels[id];
            option.addEventListener("click", () => {
                choose(id);
                input.focus();
            });
            results.append(option);
        }
    });
    input.addEventListener("keydown", (event) => {
        if (event.key === "Escape") {
            results.hidden = true;
            matches = [];
        }
        if (event.key === "Enter" && matches.length) {
            event.preventDefault();
            choose(matches[0]);
        }
    });
    document.addEventListener("focusin", (event) => {
        if (!event.target.closest(".search")) results.hidden = true;
    });
    select.addEventListener("change", draw);
    nodeSelect.addEventListener("change", draw);
    canvas.addEventListener("click", (event) => {
        const [px, py] = pointer(canvas, event);
        let best = Infinity;
        let hit;
        positions.forEach(([x, y], i) => {
            const distance = Math.hypot(x - px, y - py);
            const radius = 10 + Math.sqrt(data.nodes[i].rows.length) * 0.62;
            if (distance < best && distance < radius) {
                hit = i;
                best = distance;
            }
        });
        if (hit !== undefined) {
            nodeSelect.value = hit;
            draw();
        }
    });
    choose(selected < 0 ? 0 : selected);
}

function renderTorus(data) {
    const graph = byId("torus-graph");
    const nerve = byId("torus-nerve");
    const table = byId("torus-grid");
    let active;

    function draw(row, col, button) {
        active?.setAttribute("aria-pressed", "false");
        active = button;
        active.setAttribute("aria-pressed", "true");
        const { points, edges, faces, components, betti } = data.cells[row][col];
        const mean = [0, 1].map((axis) => points.reduce((sum, point) => sum + point[axis], 0) / points.length);
        const centered = points.map(([x, y]) => [x - mean[0], y - mean[1]]);
        const angle = 0.5 * Math.atan2(
            2 * centered.reduce((sum, [x, y]) => sum + x * y, 0),
            centered.reduce((sum, [x, y]) => sum + x * x - y * y, 0)
        );
        const cos = Math.cos(angle);
        const sin = Math.sin(angle);
        const oriented = centered.map(([x, y]) => [cos * x + sin * y, -sin * x + cos * y]);
        const positions = frame(oriented, graph.width, graph.height, 20);
        for (const [canvas, filled] of [[graph, []], [nerve, faces]]) {
            const ctx = canvas.getContext("2d");
            ctx.clearRect(0, 0, canvas.width, canvas.height);
            ctx.fillStyle = "#af8dd7b0";
            for (const [a, b, c] of filled.map((face) => face.map((id) => positions[id - 1]))) {
                ctx.beginPath();
                ctx.moveTo(...a);
                ctx.lineTo(...b);
                ctx.lineTo(...c);
                ctx.closePath();
                ctx.fill();
            }
            for (const edge of edges) line(ctx, edge.map((id) => positions[id - 1]), "#604379", 1.8);
            for (const point of positions) dot(ctx, point, 4.8, "#331b52");
        }
        byId("torus-graph-count").textContent = `β₁ = ${betti[0]}`;
        byId("torus-nerve-count").textContent = `β₁ = ${betti[1]}`;
        byId("torus-state").textContent = `${data.intervals[row]} intervals, expansion ${data.expansions[col].toFixed(1)}. ${components} connected ${components === 1 ? "component" : "components"}, ${faces.length} filled ${faces.length === 1 ? "triangle" : "triangles"}.`;
    }

    function heading(row, label, scope) {
        const cell = document.createElement("th");
        cell.textContent = label;
        cell.scope = scope;
        row.append(cell);
    }
    const labels = table.createTHead().insertRow();
    heading(labels, "Intervals / expansion", "col");
    for (const value of data.expansions) heading(labels, value.toFixed(1), "col");
    const tbody = table.createTBody();
    data.cells.forEach((items, i) => {
        const row = tbody.insertRow();
        heading(row, data.intervals[i], "row");
        items.forEach(({ betti, components }, j) => {
            const button = document.createElement("button");
            button.type = "button";
            button.textContent = betti[1];
            button.setAttribute("aria-label", `${data.intervals[i]} intervals, expansion ${data.expansions[j].toFixed(1)}, β₁ ${betti[1]}`);
            button.setAttribute("aria-pressed", "false");
            button.classList.toggle("expected-holes", components === 1 && betti[1] === 2);
            row.insertCell().append(button);
            button.addEventListener("click", () => draw(i, j, button));
            if (data.intervals[i] === 10 && data.expansions[j] === 1.4) draw(i, j, button);
        });
    });
}

function renderRhythm(data) {
    const wave = byId("wave");
    const cloud = byId("delay-plot");
    const bars = byId("rhythm-bars");
    const slider = byId("window");
    const select = byId("rhythm-signal");
    const choices = byId("rhythm-choices");
    const waveCtx = wave.getContext("2d");
    const cloudCtx = cloud.getContext("2d");
    const barCtx = bars.getContext("2d");
    const scenarios = [data.ordered, data.noisy, data.shuffled];
    const amplitude = Math.max(...scenarios.flatMap(({ signal }) => signal.map(Math.abs)));
    const maxDeath = Math.max(...scenarios.flatMap(({ bars }) => bars.map((bar) => bar.death)));
    const limits = [-amplitude, amplitude, -amplitude, amplitude];
    const rowSpacing = 26;
    const firstRow = 24;
    let picked = 0;
    slider.max = data.ordered.signal.length - data.delay - 1;

    function pick(index) {
        if (index < 0 || index >= data[select.value].bars.length) return;
        picked = index;
        draw();
    }
    function updateChoices() {
        picked = 0;
        choices.replaceChildren(...data[select.value].bars.map((bar, i) => {
            const button = document.createElement("button");
            button.type = "button";
            button.textContent = `Bar ${i + 1}`;
            button.setAttribute("aria-label", `Bar ${i + 1}, persistence ${(bar.death - bar.birth).toFixed(2)}`);
            button.addEventListener("click", () => pick(i));
            return button;
        }));
    }
    function draw() {
        const { signal, bars: intervals } = data[select.value];
        const start = Number(slider.value);
        const end = start + data.delay;
        const wavePoints = signal.map((value, i) => [
            17 + (wave.width - 34) * i / (signal.length - 1),
            wave.height / 2 - value * (wave.height / 2 - 16) / amplitude,
        ]);
        const points = signal.slice(0, -data.delay).map((value, i) => [value, signal[i + data.delay]]);
        const projected = frame(points, cloud.width, cloud.height, 17, limits);

        waveCtx.clearRect(0, 0, wave.width, wave.height);
        waveCtx.fillStyle = "#e5d6fa";
        waveCtx.fillRect(wavePoints[start][0], 1, wavePoints[end][0] - wavePoints[start][0], wave.height - 2);
        line(waveCtx, wavePoints, "#755588", 1.5);
        dot(waveCtx, wavePoints[start], 5.8, "#5a2e88");
        dot(waveCtx, wavePoints[end], 5.8, "#5a2e88");

        cloudCtx.clearRect(0, 0, cloud.width, cloud.height);
        line(cloudCtx, [[16, cloud.height / 2], [cloud.width - 16, cloud.height / 2]], "#ddcfe6");
        line(cloudCtx, [[cloud.width / 2, 14], [cloud.width / 2, cloud.height - 14]], "#ddcfe6");
        for (const point of projected) dot(cloudCtx, point, 3, "#8e73abbb");
        const { cycle, birth, death } = intervals[picked];
        for (const edge of cycle) line(cloudCtx, frame(edge, cloud.width, cloud.height, 17, limits), "#ad4d55", 2.5);
        dot(cloudCtx, projected[start], 7, "#5a2e88", "#fff");

        barCtx.clearRect(0, 0, bars.width, bars.height);
        const x = (distance) => 26 + (bars.width - 53) * distance / maxDeath;
        const axisY = bars.height - 42;
        intervals.forEach((bar, i) => {
            const y = firstRow + i * rowSpacing;
            line(barCtx, [[x(bar.birth), y], [x(bar.death), y]], i === picked ? "#ad4d55" : "#947eb0", i === picked ? 6 : 4);
        });
        line(barCtx, [[x(0), axisY], [x(maxDeath), axisY]], "#aa98bb");
        text(barCtx, "Filtration distance", x(0), axisY + 24);
        text(barCtx, maxDeath.toFixed(2), x(maxDeath), axisY - 6, "#5c4c69", "right");
        [...choices.children].forEach((button, i) => button.setAttribute("aria-pressed", String(i === picked)));
        byId("rhythm-state").textContent = `Samples ${start + 1} and ${end + 1}. Bar ${picked + 1} shows a cycle born at ${birth.toFixed(2)} with a lifetime of ${(death - birth).toFixed(2)}.`;
    }
    slider.addEventListener("input", draw);
    select.addEventListener("change", () => {
        updateChoices();
        draw();
    });
    bars.addEventListener("click", (event) => {
        const [, y] = pointer(bars, event);
        pick(Math.round((y - firstRow) / rowSpacing));
    });
    updateChoices();
    draw();
}

function renderDragon(data) {
    const { points, series } = data;
    const canvas = byId("dragon-cloud");
    const ctx = canvas.getContext("2d");
    const slider = byId("dragon-angle");
    const center = [0, 1, 2].map((axis) => {
        const values = points.map((p) => p[axis]);
        return (Math.max(...values) + Math.min(...values)) / 2;
    });
    const centered = points.map((p) => p.map((value, i) => value - center[i]));
    const radius = Math.max(...centered.map((p) => Math.hypot(...p)));

    function draw() {
        const angle = Number(slider.value) * Math.PI / 180;
        const cosine = Math.cos(angle);
        const sine = Math.sin(angle);
        const rotated = centered.map(([x, y, z]) => {
            const depth = -sine * x + cosine * z;
            return [cosine * x + sine * z, 0.95 * y - 0.31 * depth, 0.31 * y + 0.95 * depth];
        }).sort((a, b) => a[2] - b[2]);
        const projected = frame(rotated, canvas.width, canvas.height, 30, [-radius, radius, -radius, radius]);
        ctx.clearRect(0, 0, canvas.width, canvas.height);
        for (const [i, point] of projected.entries()) {
            const t = (1 + rotated[i][2] / radius) / 2;
            dot(ctx, point, 1.15 + 1.05 * t, `hsl(${278 + 100 * t} 85% ${53 + 35 * t}% / ${0.38 + 0.58 * t})`);
        }
    }
    const chart = byId("dragon-runs");
    const chartCtx = chart.getContext("2d");
    const table = byId("dragon-samples");
    const ms = (time) => time.toFixed(2);
    const high = Math.ceil(Math.max(...series.flatMap((row) => row.ms)) / 10) * 10;
    const x = (time) => 175 + (chart.width - 199) * time / high;
    const colors = ["#b9f9f1", "#f5aa70"];
    byId("dragon-versions").textContent = series.map((row) =>
        Object.entries(row.versions).map(([name, version]) =>
            `${name === "gudhi" ? "GUDHI" : name} ${version}`).join(", ")
    ).join(" / ");
    const labels = table.createTHead().insertRow();
    for (const label of ["Run", ...series.map((row) => row.name)]) {
        const th = document.createElement("th");
        th.scope = "col";
        th.textContent = label;
        labels.append(th);
    }
    const samples = table.createTBody();
    series[0].ms.forEach((_, i) => {
        const row = samples.insertRow();
        for (const value of [i + 1, ...series.map((entry) => ms(entry.ms[i]))]) row.insertCell().textContent = value;
    });
    for (let time = 0; time <= high; time += 10) {
        line(chartCtx, [[x(time), 20], [x(time), 127]], "#654d77");
        text(chartCtx, time, x(time), 147, "#e7d4f6", "center");
    }
    series.forEach((row, i) => {
        const y = 49 + i * 47;
        text(chartCtx, row.name, 15, y + 6, colors[i]);
        row.ms.forEach((time, n) => dot(chartCtx, [x(time), y + (n - 3) * 3.5], 4.1, colors[i]));
        line(chartCtx, [[x(row.median_ms), y - 17], [x(row.median_ms), y + 17]], colors[i], 1.2);
    });
    slider.addEventListener("input", draw);
    draw();
}

function renderClustering(datasets) {
    const select = byId("cluster-data");
    const container = byId("cluster-runs");
    const palette = ["#95496d", "#555eb0", "#138276", "#bf683c", "#795296", "#6b8529", "#317d9a", "#a75a49"];
    select.replaceChildren(...datasets.map(({ name }, i) => option(i, name)));

    function draw() {
        const { points, runs, k, radius } = datasets[Number(select.value)];
        const width = 260, height = 260;
        const coords = frame(points, width, height, 16, [-1.85, 1.85, -1.85, 1.85]);
        container.replaceChildren(...runs.map((run) => {
            const fig = document.createElement("figure");
            const caption = document.createElement("figcaption");
            caption.textContent = `τ = ${run.tau.toPrecision(3)} · ${run.count} groups`;
            const canvas = document.createElement("canvas");
            canvas.width = width;
            canvas.height = height;
            canvas.setAttribute("role", "img");
            canvas.setAttribute("aria-label", caption.textContent);
            const ctx = canvas.getContext("2d");
            const colors = new Map([...new Set(run.labels)].map((label, i) =>
                [label, palette[i] ?? `hsl(${i * 137.508} 51% 41%)`]));
            line(ctx, [[width / 2, 13], [width / 2, height - 13]], "#e3d6ee");
            line(ctx, [[13, height / 2], [width - 13, height / 2]], "#e3d6ee");
            coords.forEach((point, i) => dot(ctx, point, 3.35, colors.get(run.labels[i]), "#fbf7fd"));
            fig.append(caption, canvas);
            return fig;
        }));
        byId("cluster-state").textContent = `${points.length} points · density k = ${k} · proximity radius = ${radius}. Only the merge threshold changes across panels.`;
    }
    select.addEventListener("change", draw);
    draw();
}

function renderInference(data) {
    const select = byId("inference-data");
    const points = byId("inference-points");
    const hist = byId("inference-null");
    const pointCtx = points.getContext("2d");
    const histCtx = hist.getContext("2d");
    const bins = 17;
    const high = Math.max(...data.contrasts.flatMap((row) => [row.observed, ...row.null])) * 1.08;
    const peak = Math.max(...data.contrasts.flatMap((row) => histogram(row.null, 0, high, bins)));
    const margin = 27;
    const bottom = hist.height - 38;
    const referenceColor = "#426e9b";
    const sampleColor = "#a64d57";

    function draw() {
        const { sample, observed, pvalue, null: distribution } = data.contrasts[Number(select.value)];
        const bounds = [-1.2, 1.2, -1.2, 1.2];
        pointCtx.clearRect(0, 0, points.width, points.height);
        for (const [cloud, color] of [[data.control, referenceColor], [sample, sampleColor]]) {
            for (const point of frame(cloud, points.width, points.height, 23, bounds)) {
                dot(pointCtx, point, 4.7, color, "#fbf7fd");
            }
        }
        text(pointCtx, "Reference circle", 14, 23, referenceColor);
        text(pointCtx, "Second sample", points.width - 14, 23, sampleColor, "right");

        histCtx.clearRect(0, 0, hist.width, hist.height);
        const x = (value) => margin + value / high * (hist.width - 2 * margin);
        histogram(distribution, 0, high, bins).forEach((count, i) => {
            const height = count / peak * (bottom - 46);
            histCtx.fillStyle = "#b194cf";
            const left = x(i / bins * high);
            const right = x((i + 1) / bins * high);
            histCtx.fillRect(left + 1, bottom - height, right - left - 2, height);
        });
        line(histCtx, [[x(0), bottom], [x(high), bottom]], "#aa98bb");
        line(histCtx, [[x(observed), 36], [x(observed), bottom]], sampleColor, 3);
        text(histCtx, "Observed", Math.min(x(observed), hist.width - 32), 25, sampleColor, "center");
        text(histCtx, "0", x(0), bottom + 23);
        text(histCtx, "W₂²", hist.width / 2, bottom + 23, "#594767", "center");
        text(histCtx, high.toFixed(2), x(high), bottom + 23, "#594767", "right");

        const extreme = distribution.filter((value) => value >= observed).length;
        byId("inference-state").textContent = `Observed W₂² = ${observed.toPrecision(3)}. ${extreme} of ${data.n_perm} relabellings are as extreme. Monte Carlo p = ${pvalue.toFixed(2)}.`;
    }
    select.addEventListener("change", draw);
    draw();
}

const demos = globalThis.showcaseData ?? {};
const renderers = { m87: renderM87, soccer: renderSoccer, torus: renderTorus, rhythm: renderRhythm,
    dragon: renderDragon, clustering: renderClustering, inference: renderInference };
for (const [name, render] of Object.entries(renderers)) {
    if (demos[name]) render(demos[name]);
}
