import 'dart:convert';

import 'guided_wayfinding.dart';

/// Builds a low eye-level Three.js 3D navigation view directly over the
/// uploaded top-view map or floor-plan [imageUrl], looking forward from the
/// starting point toward the destination with glowing markings and arrows.
String buildThreeDMapHtml({
  required String imageUrl,
  required List<Map<String, dynamic>> buildings,
  required List<PathPoint> route,
}) {
  final specJson = jsonEncode({
    'imageUrl': imageUrl,
    'buildings': buildings,
    'route': route.map((p) => p.toJson()).toList(),
  });

  return '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>
  html, body { margin:0; padding:0; width:100%; height:100%; overflow:hidden; background:#090d16; font-family:system-ui,sans-serif; }
  canvas { display:block; width:100%; height:100%; }
  #hint { position:absolute; left:10px; bottom:10px; background:rgba(0,0,0,0.62); color:#cbd5e1; font-size:11px; padding:4px 10px; border-radius:999px; pointer-events:none; }
</style>
<script src="https://cdn.jsdelivr.net/npm/three@0.128.0/build/three.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/controls/OrbitControls.js"></script>
</head>
<body>
<div id="hint">Eye-level 3D • Drag to look around • Pinch to zoom</div>
<script>
const SPEC = $specJson;
const W = 14, D = 10.5;

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x090d16);
scene.fog = new THREE.FogExp2(0x090d16, 0.018);

const camera = new THREE.PerspectiveCamera(52, window.innerWidth / window.innerHeight, 0.1, 100);
const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
document.body.appendChild(renderer.domElement);

const controls = new THREE.OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;
controls.dampingFactor = 0.08;
controls.maxPolarAngle = Math.PI / 2.08;
controls.minDistance = 2.0;
controls.maxDistance = 24;

scene.add(new THREE.AmbientLight(0xffffff, 0.95));
const dirLight = new THREE.DirectionalLight(0xffffff, 0.55);
dirLight.position.set(5, 10, 6);
scene.add(dirLight);

// Ground plane with uploaded campus top-view / floor-plan image
const groundGeo = new THREE.PlaneGeometry(W, D);
const groundMat = new THREE.MeshBasicMaterial({ color: 0x162033 });
const ground = new THREE.Mesh(groundGeo, groundMat);
ground.rotation.x = -Math.PI / 2;
scene.add(ground);

if (SPEC.imageUrl && SPEC.imageUrl.trim().length > 0) {
  const loader = new THREE.TextureLoader();
  loader.setCrossOrigin('anonymous');
  loader.load(SPEC.imageUrl, (tex) => {
    tex.anisotropy = renderer.capabilities.getMaxAnisotropy();
    tex.minFilter = THREE.LinearFilter;
    groundMat.map = tex;
    groundMat.color.setHex(0xffffff);
    groundMat.needsUpdate = true;
  });
} else {
  const grid = new THREE.GridHelper(W, 14, 0x334155, 0x1e293b);
  grid.position.y = 0.01;
  scene.add(grid);
}

function normToWorld(nx, ny) {
  return new THREE.Vector3((nx - 0.5) * W, 0, (ny - 0.5) * D);
}

function makeBadge(text, borderHex) {
  const c = document.createElement('canvas');
  c.width = 256; c.height = 64;
  const ctx = c.getContext('2d');
  ctx.fillStyle = 'rgba(9,13,22,0.88)';
  ctx.fillRect(6, 10, 244, 44);
  ctx.strokeStyle = borderHex;
  ctx.lineWidth = 3;
  ctx.strokeRect(6, 10, 244, 44);
  ctx.fillStyle = '#ffffff';
  ctx.font = 'bold 20px system-ui, sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(String(text || '').slice(0, 18), 128, 32);
  const tex = new THREE.CanvasTexture(c);
  const sprite = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, transparent: true }));
  sprite.scale.set(2.0, 0.5, 1);
  return sprite;
}

// Route markings directly on the tilted map
const pts = (SPEC.route || []).map(p => {
  const v = normToWorld(p.x, p.y);
  v.y = 0.08;
  return v;
});

let curve = null;
let runner = null;
if (pts.length >= 2) {
  curve = new THREE.CatmullRomCurve3(pts);

  // Outer glow + inner bright route ribbon
  const glowTube = new THREE.Mesh(
    new THREE.TubeGeometry(curve, 64, 0.14, 8, false),
    new THREE.MeshBasicMaterial({ color: 0x5eead4, transparent: true, opacity: 0.35 })
  );
  scene.add(glowTube);

  const coreTube = new THREE.Mesh(
    new THREE.TubeGeometry(curve, 64, 0.065, 8, false),
    new THREE.MeshBasicMaterial({ color: 0x5eead4 })
  );
  scene.add(coreTube);

  // Directional 3D chevron arrows along route
  for (let i = 0; i < pts.length - 1; i++) {
    const a = pts[i], b = pts[i + 1];
    const dir = new THREE.Vector3().subVectors(b, a);
    if (dir.length() < 0.05) continue;
    dir.normalize();
    const mid = new THREE.Vector3().addVectors(a, b).multiplyScalar(0.5);
    const arrow = new THREE.Mesh(
      new THREE.ConeGeometry(0.18, 0.42, 12),
      new THREE.MeshBasicMaterial({ color: 0xfacc15 })
    );
    arrow.position.copy(mid).setY(0.20);
    arrow.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir);
    scene.add(arrow);
  }

  // Start & End floating pins
  const startPos = pts[0];
  const startPin = new THREE.Mesh(
    new THREE.CylinderGeometry(0.14, 0.14, 0.5, 16),
    new THREE.MeshBasicMaterial({ color: 0x38bdf8 })
  );
  startPin.position.copy(startPos).setY(0.28);
  scene.add(startPin);
  const startLbl = makeBadge('START', '#38bdf8');
  startLbl.position.copy(startPos).setY(0.85);
  scene.add(startLbl);

  const endPos = pts[pts.length - 1];
  const endPin = new THREE.Mesh(
    new THREE.CylinderGeometry(0.16, 0.16, 0.6, 16),
    new THREE.MeshBasicMaterial({ color: 0x4ade80 })
  );
  endPin.position.copy(endPos).setY(0.32);
  scene.add(endPin);
  const endLbl = makeBadge('DESTINATION', '#4ade80');
  endLbl.position.copy(endPos).setY(0.95);
  scene.add(endLbl);

  // Moving navigation beacon
  runner = new THREE.Mesh(
    new THREE.SphereGeometry(0.16, 16, 16),
    new THREE.MeshBasicMaterial({ color: 0xffffff })
  );
  scene.add(runner);

  // Low eye-level camera positioned behind START looking forward toward DESTINATION
  const forward = new THREE.Vector3().subVectors(endPos, startPos);
  if (forward.length() < 0.1) forward.set(0, 0, -1);
  forward.normalize();
  const camPos = startPos.clone().addScaledVector(forward, -3.4);
  camPos.y = 2.35;
  camera.position.copy(camPos);
  const lookAt = startPos.clone().addScaledVector(forward, 3.2);
  lookAt.y = 0.2;
  controls.target.copy(lookAt);
} else {
  // Default low eye-level perspective looking forward across the map
  camera.position.set(0, 2.8, 7.2);
  controls.target.set(0, 0.1, -0.8);
}

controls.update();

window.addEventListener('resize', () => {
  camera.aspect = window.innerWidth / window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(window.innerWidth, window.innerHeight);
});

let t = 0;
function animate() {
  requestAnimationFrame(animate);
  if (curve && runner) {
    t = (t + 0.004) % 1;
    runner.position.copy(curve.getPointAt(t));
    runner.position.y = 0.18;
  }
  controls.update();
  renderer.render(scene, camera);
}
animate();
</script>
</body>
</html>
''';
}
