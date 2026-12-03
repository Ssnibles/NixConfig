const clockEl = document.getElementById('clock');
const dateEl = document.getElementById('date');

const pad = (value) => String(value).padStart(2, '0');

function render() {
  const now = new Date();

  clockEl.textContent = `${pad(now.getHours())}:${pad(now.getMinutes())}`;
  dateEl.textContent = now.toLocaleDateString(undefined, {
    weekday: 'long',
    month: 'long',
    day: 'numeric',
  });

  // Wake on the next minute boundary. The display only changes once a minute,
  // and a one second interval would drift from the wall clock.
  setTimeout(render, (60 - now.getSeconds()) * 1000 - now.getMilliseconds());
}

render();
