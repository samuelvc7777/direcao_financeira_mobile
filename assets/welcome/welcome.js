'use strict';

const $ = selector => document.querySelector(selector);
const bridge = window.Direcao;
const voice = $('#voice');
const effect = $('#effect');
effect.volume = .26;
const sound = $('#sound');
const next = $('#next');
const skip = $('#skip');
const dots = [...document.querySelectorAll('nav button')];
const motion = matchMedia('(prefers-reduced-motion: reduce)');
const moments = [
  ['Bem-vindo!', 'Seu trabalho,', 'suas finanças.', $('p').textContent],
  ['Controle de trabalho', 'Quanto rendeu', 'sua jornada?',
    'Registre corridas, acompanhe os custos e veja quanto sobrou no fim do dia.'],
  ['Gestão financeira', 'Do volante', 'à carteira.',
    'Organize suas contas, acompanhe os gastos e planeje o próximo mês.']
];
let stage = 0;
let speaking = false;
let leaving = false;
let reduced = motion.matches;

function setMotion(value) {
  reduced = value;
  document.body.classList.toggle('reduced', reduced);
  window.dispatchEvent(new CustomEvent('motionchange', {detail: reduced}));
}
motion.addEventListener('change', () => setMotion(motion.matches));
function silence() {
  speaking = false;
  voice.pause();
  effect.pause();
  sound.setAttribute('aria-pressed', 'false');
  sound.lastElementChild.textContent = 'Ouvir';
}
function narrate() {
  speaking = true;
  sound.setAttribute('aria-pressed', 'true');
  sound.lastElementChild.textContent = 'Pausar';
  effect.currentTime = 0;
  effect.play().catch(() => {});
  voice.play().catch(error => {
    if (error.name === 'AbortError') return;
    silence();
    $('#status').textContent = 'Áudio indisponível. Continue pelos botões.';
    setTimeout(() => $('#status').textContent = '', 3000);
  });
}
function show(index) {
  if (leaving || index < 0 || index >= moments.length) return;
  stage = index;
  const [label, first, second, description] = moments[index];
  $('#label').textContent = label;
  $('h1').firstChild.textContent = first;
  $('em').textContent = second;
  $('p').textContent = description;
  dots.forEach((dot, i) => i === index ? dot.setAttribute('aria-current', 'step') :
    dot.removeAttribute('aria-current'));
  const last = index === moments.length - 1;
  next.firstElementChild.textContent = last ? (bridge ? 'Começar' : 'Rever apresentação') : 'Continuar';
  skip.hidden = last;
  if (!reduced) $('#copy').animate([{opacity: .2, transform: 'translateY(10px)'}, {opacity: 1, transform:'none'}], {duration: 360, easing:'ease-out'});
  voice.src = '../audio/capi/intro' + index + '.mp3';
  if (speaking) narrate();
  window.dispatchEvent(new CustomEvent('moment', {detail: index}));
  bridge?.postMessage('stage:' + index);
}
function finish() {
  if (leaving) return;
  silence();
  if (!bridge) return show(stage === 2 ? 0 : 2);
  leaving = true;
  bridge.postMessage('start');
}
voice.onended = () => {
  if (speaking && stage < 2) show(stage + 1);
  else silence();
};
sound.onclick = () => speaking ? silence() : narrate();
next.onclick = () => stage === 2 ? finish() : show(stage + 1);
skip.onclick = finish;
dots.forEach((dot, i) => dot.onclick = () => show(i));
document.addEventListener('keydown', e => {
  if (e.key === 'ArrowLeft') show(stage - 1);
  if (e.key === 'ArrowRight') show(stage + 1);
});
let startX, startY;
$('#art').addEventListener('pointerdown', e => {
  startX = e.clientX;
  startY = e.clientY;
  e.currentTarget.setPointerCapture(e.pointerId);
});
$('#art').addEventListener('pointerup', e => {
  if (Math.abs(e.clientX - startX) > 50 && Math.abs(e.clientY - startY) < 50)
    show(stage + (e.clientX > startX ? -1 : 1));
});
document.addEventListener('visibilitychange', () => {
  if (document.hidden) silence();
});
window.welcome = {
  configure(greeting, disableAnimations, index) {
    moments[0][0] = greeting;
    setMotion(disableAnimations || motion.matches);
    show(index);
  },
  pause: silence,
  unlock() { leaving = false; }
};
for (let i = 0; i < 35; i++) {
  const star = document.createElement('i');
  star.style.left = (i * 37 + 6) % 100 + '%';
  star.style.top = (i * 53 + 27) % 100 + '%';
  star.style.animationDelay = '-' + i * .7 + 's';
  $('#stars').append(star);
}
bridge?.postMessage('ready');
