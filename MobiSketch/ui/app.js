const widthInput = document.getElementById('width');
const heightInput = document.getElementById('height');
const depthInput = document.getElementById('depth');
const thicknessSelect = document.getElementById('thickness');
const hasBackCheckbox = document.getElementById('has_back');
const backThicknessField = document.getElementById('back_thickness_field');
const backThicknessSelect = document.getElementById('back_thickness');
const statusEl = document.getElementById('status');
const previewList = document.getElementById('preview_list');
const generateBtn = document.getElementById('generate');
const exportBtn = document.getElementById('export');

function setStatus(message) {
  statusEl.textContent = message;
}

function setPreview(items) {
  previewList.innerHTML = '';
  if (!items || items.length === 0) {
    return;
  }

  items.forEach((item) => {
    const li = document.createElement('li');
    li.textContent = `${item.qty}x ${item.name} - ${item.size} (esp. ${item.thickness}mm)`;
    previewList.appendChild(li);
  });
}

function collectPayload() {
  return JSON.stringify({
    width: Number(widthInput.value),
    height: Number(heightInput.value),
    depth: Number(depthInput.value),
    thickness: Number(thicknessSelect.value),
    has_back: hasBackCheckbox.checked,
    back_thickness: Number(backThicknessSelect.value)
  });
}

function toggleBackThickness() {
  backThicknessField.style.display = hasBackCheckbox.checked ? 'block' : 'none';
}

hasBackCheckbox.addEventListener('change', toggleBackThickness);

generateBtn.addEventListener('click', () => {
  window.sketchup.generate_cabinet(collectPayload());
});

exportBtn.addEventListener('click', () => {
  window.sketchup.export_cutlist(collectPayload());
});

toggleBackThickness();
window.setStatus = setStatus;
window.setPreview = setPreview;
