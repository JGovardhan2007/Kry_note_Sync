import 'dart:convert';

import 'guided_wayfinding.dart';

/// Builds a self-contained Three.js 3D scene that maps [imageUrl] onto a 3D
/// ground plane, extrudes 3D [buildings] / rooms above it, and renders
/// animated 3D directional arrows along [route] from start to end.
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
<div id="hint">Drag to orbit 3D • Pinch/scroll to zoom</div>
<script>
const SPEC = $specJson;
const W = 12, D = 9;

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x090d16);
scene.fog = new THREE.FogExp2(0x090d16, 0.025);

const camera = new THREE.PerspectiveCamera(45, window.innerWidth / window.innerHeight, 0.1, 100);
camera.position.set(0, 9.5, 9.5);

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
document.body.appendChild(renderer.domElement);

const controls = new THREE.OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;
controls.dampingFactor = 0.08;
controls.maxPolarAngle = Math.PI / 2.15;
controls.minDistance = 4;
controls.maxDistance = 22;

scene.add(new THREE.AmbientLight(0xffffff, 0.78));
const dirLight = new THREE.DirectionalLight(0xffffff, 0.85);
dirLight.position.set(6, 12, 8);
scene.add(dirLight);

// Ground plane (uploaded campus/floor plan image or grid)
const groundGeo = new THREE.PlaneGeometry(W, D);
const groundMat = new THREE.MeshStandardMaterial({ color: 0x162033, roughness: 0.9 });
const ground = new THREE.Mesh(groundGeo, groundMat);
ground.rotation.x = -Math.PI / 2;
scene.add(ground);

if (SPEC.imageUrl && SPEC.imageUrl.trim().length > 0) {
  const loader = new THREE.TextureLoader();
  loader.setCrossOrigin('anonymous');
  loader.load(SPEC.imageUrl, (tex) => {
    groundMat.map = tex;
    groundMat.color.setHex(0xffffff);
    groundMat.needsUpdate = true;
  });
} else {
  const grid = new THREE.GridHelper(W, 12, 0x334155, 0x1e293b);
  grid.position.y = 0.01;
  scene.add(grid);
}

function normToWorld(nx, ny) {
  return new THREE.Vector3((nx - 0.5) * W, 0, (ny - 0.5) * D);
}

function makeLabel(text) {
  const c = document.createElement('canvas');
  c.width = 256; c.height = 64;
  const ctx = c.getContext('2d');
  ctx.fillStyle = 'rgba(10,14,24,0.82)';
  ctx.fillRect(4, 10, 248, 44);
  ctx.strokeStyle = 'rgba(94,234,212,0.55)';
  ctx.lineWidth = 2;
  ctx.strokeRect(4, 10, 248, 44);
  ctx.fillStyle = '#ffffff';
  ctx.font = 'bold 20px system-ui, sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(String(text || '').slice(0, 20), 128, 32);
  const tex = new THREE.CanvasTexture(c);
  const mat = new THREE.SpriteMaterial({ map: tex, transparent: true });
  const sprite = new THREE.Sprite(mat);
  sprite.scale.set(1.9, 0.48, 1);
  return sprite;
}

// 3D Extruded Buildings / Rooms
for (const b of (SPEC.buildings || [])) {
  const bw = Math.max(0.45, (b.w || 0.1) * W);
  const bd = Math.max(0.45, (b.h || 0.08) * D);
  const bh = Math.max(0.35, b.height || 1.0);
  const pos = normToWorld(b.x ?? 0.5, b.y ?? 0.5);

  const boxGeo = new THREE.BoxGeometry(bw, bh, bd);
  const col = new THREE.Color(b.color || '#6366F1');
  const boxMat = new THREE.MeshStandardMaterial({
    color: col,
    transparent: true,
    opacity: 0.72,
    roughness: 0.35,
  });
  const mesh = new THREE.Mesh(boxGeo, boxMat);
  mesh.position.set(pos.x, bh / 2, pos.z);
  scene.add(mesh);

  const edges = new THREE.LineSegments(
    new THREE.EdgesGeometry(boxGeo),
    new THREE.LineBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.45 })
  );
  edges.position.copy(mesh.position);
  scene.add(edges);

  if (b.label) {
    const lbl = makeLabel(b.label);
    lbl.position.set(pos.x, bh + 0.45, pos.z);
    scene.add(lbl);
  }
}

// 3D Route Tube + Directional Arrows
const pts = (SPEC.route || []).map(p => {
  const v = normToWorld(p.x, p.y);
  v.y = 0.14;
  return v;
});

let curve = null;
let runner = null;
if (pts.length >= 2) {
  curve = new THREE.CatmullRomCurve3(pts);
  const tubeGeo = new THREE.TubeGeometry(curve, 48, 0.07, 8, false);
  const tubeMat = new THREE.MeshBasicMaterial({ color: 0x5eead4 });
  scene.add(new THREE.Mesh(tubeGeo, tubeMat));

  // Directional 3D arrow cones along each segment
  for (let i = 0; i < pts.length - 1; i++) {
    const a = pts[i], b = pts[i + 1];
    const dir = new THREE.Vector3().subVectors(b, a);
    const len = dir.length();
    if (len < 0.05) continue;
    dir.normalize();
    const mid = new THREE.Vector3().addVectors(a, b).multiplyScalar(0.5);
    const cone = new THREE.Mesh(
      new THREE.ConeGeometry(0.16, 0.38, 12),
      new THREE.MeshBasicMaterial({ color: 0xfacc15 })
    );
    cone.position.copy(mid);
    cone.position.y = 0.24;
    cone.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir);
    scene.add(cone);
  }

  // Start & End 3D pins
  const startPin = new THREE.Mesh(
    new THREE.CylinderGeometry(0.18, 0.18, 0.45, 16),
    new THREE.MeshBasicMaterial({ color: 0x38bdf8 })
  );
  startPin.position.copy(pts[0]).setY(0.25);
  scene.add(startPin);

  const endPin = new THREE.Mesh(
    new THREE.CylinderGeometry(0.22, 0.22, 0.55, 16),
    new THREE.MeshBasicMaterial({ color: 0x4ade80 })
  );
  endPin.position.copy(pts[pts.length - 1]).setY(0.3);
  scene.add(endPin);

  runner = new THREE.Mesh(
    new THREE.SphereGeometry(0.16, 16, 16),
    new THREE.MeshBasicMaterial({ color: 0xffffff })
  );
  scene.add(runner);
}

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
    runner.position.y = 0.22;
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
