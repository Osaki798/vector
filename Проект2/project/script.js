const products = [
  { id: 1, name: 'VECTOR / 01', detail: 'Ryzen 5 7500F · RTX 4060 · 32 ГБ', price: 119900, category: 'pc', tag: 'ХИТ ПРОДАЖ', image: 'https://images.unsplash.com/photo-1587202372775-e229f172b9d7?auto=format&fit=crop&w=900&q=85' },
  { id: 2, name: 'VECTOR / 02', detail: 'Ryzen 7 7700 · RTX 4070 SUPER · 32 ГБ', price: 189900, category: 'pc', tag: '4K READY', image: 'https://images.unsplash.com/photo-1593640408182-31c70c8268f5?auto=format&fit=crop&w=900&q=85' },
  { id: 3, name: 'VECTOR / MINI', detail: 'Ryzen 5 5600 · RTX 4060 · 16 ГБ', price: 89900, category: 'pc', tag: 'КОМПАКТНЫЙ', image: 'https://images.unsplash.com/photo-1587202372634-32705e3bf49c?auto=format&fit=crop&w=900&q=85' },
  { id: 4, name: 'Windows 11 Home', detail: 'Лицензия · установка и настройка', price: 12990, category: 'windows', tag: 'HOME' },
  { id: 5, name: 'Windows 11 Pro', detail: 'Лицензия · для работы и игр', price: 18990, category: 'windows', tag: 'PRO' },
  { id: 6, name: 'KRAKEN PRO', detail: 'Игровая гарнитура · 7.1 · USB-C', price: 12990, category: 'gear', tag: 'ГАРНИТУРА', image: 'https://images.unsplash.com/photo-1599669454699-248893623440?auto=format&fit=crop&w=900&q=85' },
  { id: 7, name: 'AERO 75', detail: 'Механическая клавиатура · hot-swap', price: 10990, category: 'gear', tag: 'КЛАВИАТУРА', image: 'https://images.unsplash.com/photo-1595225476474-87563907a212?auto=format&fit=crop&w=900&q=85' },
  { id: 8, name: 'PULSE X', detail: 'Беспроводная мышь · 26 000 DPI', price: 7490, category: 'gear', tag: 'МЫШЬ', image: 'https://images.unsplash.com/photo-1527814050087-3793815479db?auto=format&fit=crop&w=900&q=85' },
];
const formatPrice = value => new Intl.NumberFormat('ru-RU').format(value) + ' ₽';
const grid = document.querySelector('#product-grid');
const cartDialog = document.querySelector('#cart-dialog');
const cart = [];
let activeFilter = 'all';
let purpose = 'Игры';
let toastTimer;

function renderProducts() {
  const shown = products.filter(product => activeFilter === 'all' || product.category === activeFilter);
  grid.innerHTML = shown.map(product => `<article class="product-card">
    <div class="product-image">${product.image ? `<img src="${product.image}" alt="${product.name}" loading="lazy">` : `<div class="windows-visual"><span>WINDOWS</span><b>11</b><small>HOME / PRO</small></div>`}<span class="product-tag">${product.tag}</span><button class="quick-add" data-add="${product.id}" aria-label="Добавить ${product.name} в корзину">+</button></div>
    <small class="product-meta">VECTOR / ${product.category.toUpperCase()}</small><h3>${product.name}</h3><p>${product.detail}</p><div class="product-buy"><strong>${formatPrice(product.price)}</strong><button data-add="${product.id}">В корзину →</button></div>
  </article>`).join('');
}
function renderCart() {
  document.querySelector('#cart-count').textContent = cart.length;
  document.querySelector('#dialog-count').textContent = cart.length;
  document.querySelector('#cart-total').textContent = formatPrice(cart.reduce((sum, item) => sum + item.price, 0));
  const items = document.querySelector('#cart-items');
  items.innerHTML = cart.length ? cart.map((item, index) => `<div class="cart-item"><div><b>${item.name}</b><small>${item.detail}</small></div><strong>${formatPrice(item.price)}</strong><button data-remove="${index}" aria-label="Удалить ${item.name}">×</button></div>`).join('') : '<p class="empty-cart">Корзина пока пуста. Добавьте товар из каталога.</p>';
}
function notify(message) {
  const toast = document.querySelector('#toast');
  toast.textContent = message;
  toast.classList.add('visible');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toast.classList.remove('visible'), 2400);
}
function addToCart(id) {
  const product = products.find(item => item.id === Number(id));
  if (!product) return;
  cart.push(product);
  renderCart();
  notify(`${product.name} добавлен в корзину`);
}
function updateRecommendation() {
  const budget = Number(document.querySelector('#budget').value);
  const product = budget < 100000 ? products[2] : budget < 160000 ? products[0] : products[1];
  document.querySelector('#budget-label').textContent = formatPrice(budget);
  document.querySelector('#rec-purpose').textContent = `${purpose.toUpperCase()} · ДО ${formatPrice(budget)}`;
  document.querySelector('#rec-name').textContent = product.name;
  document.querySelector('#rec-detail').textContent = product.detail;
  document.querySelector('#rec-price').textContent = formatPrice(product.price);
  document.querySelector('.add-recommended').dataset.add = product.id;
}

grid.addEventListener('click', event => {
  const button = event.target.closest('[data-add]');
  if (button) addToCart(button.dataset.add);
});
document.querySelector('#cart-items').addEventListener('click', event => {
  const button = event.target.closest('[data-remove]');
  if (!button) return;
  cart.splice(Number(button.dataset.remove), 1);
  renderCart();
});
document.querySelector('.filters').addEventListener('click', event => {
  const button = event.target.closest('[data-filter]');
  if (!button) return;
  activeFilter = button.dataset.filter;
  document.querySelectorAll('.filter').forEach(filter => filter.classList.toggle('active', filter === button));
  renderProducts();
});
document.querySelectorAll('.choice').forEach(button => button.addEventListener('click', () => {
  purpose = button.dataset.purpose;
  document.querySelectorAll('.choice').forEach(choice => choice.classList.toggle('selected', choice === button));
  updateRecommendation();
}));
document.querySelector('#budget').addEventListener('input', updateRecommendation);
document.querySelector('.cart-open').addEventListener('click', () => cartDialog.showModal());
document.querySelector('.cart-close').addEventListener('click', () => cartDialog.close());
document.querySelector('.checkout').addEventListener('click', () => notify('Демо-версия: оформление заказа пока не подключено'));
document.querySelector('#repair-form').addEventListener('submit', event => {
  event.preventDefault();
  document.querySelector('#repair-success').hidden = false;
  event.currentTarget.reset();
});
document.querySelector('.menu-toggle').addEventListener('click', event => {
  const nav = document.querySelector('.main-nav');
  const open = nav.classList.toggle('nav-open');
  event.currentTarget.setAttribute('aria-expanded', String(open));
});
document.querySelectorAll('.main-nav a').forEach(link => link.addEventListener('click', () => {
  document.querySelector('.main-nav').classList.remove('nav-open');
  document.querySelector('.menu-toggle').setAttribute('aria-expanded', 'false');
}));
document.querySelectorAll('[data-show-filter]').forEach(link => link.addEventListener('click', () => {
  activeFilter = link.dataset.showFilter;
  document.querySelectorAll('.filter').forEach(filter => filter.classList.toggle('active', filter.dataset.filter === activeFilter));
  renderProducts();
}));
renderProducts();
renderCart();
updateRecommendation();
