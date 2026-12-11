import { auth, db, apiFetch } from './api.js';
import { onAuthStateChanged } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js';
import { collection, query, where, getDocs } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-firestore.js';

let usuarioActual = null;

onAuthStateChanged(auth, async (user) => {
    if (!user) {
        window.location.href = 'index.html';
        return;
    }
    const sesion = JSON.parse(localStorage.getItem('usuarioLogueado') || '{}');
    usuarioActual = sesion;
    document.getElementById('nombre-usuario').textContent = sesion.nombre || user.email;
    document.getElementById('nombre-usuario-header').textContent = sesion.nombre || user.email;
    document.getElementById('avatar-inicial').textContent = (sesion.nombre || 'U').charAt(0).toUpperCase();
    cargarVehiculos();
});

async function cargarVehiculos() {
    const contenedor = document.getElementById('lista-vehiculos');
    try {
        // Leemos vehículos directamente de Firestore
        const q = query(collection(db, 'vehiculos_empresa'), where('estado', '==', 'disponible'));
        const snap = await getDocs(q);
        const vehiculos = snap.docs.map(d => ({ id: d.id, ...d.data() }));

        document.getElementById('contador-resultados').textContent = `${vehiculos.length} resultados`;
        contenedor.innerHTML = '';

        if (vehiculos.length === 0) {
            contenedor.innerHTML = '<p style="text-align:center; color:#888;">No hay vehículos disponibles</p>';
            return;
        }

        vehiculos.forEach(v => {
            const disponible = (v.disponibles || 0) > 0;
            contenedor.innerHTML += `
                <div class="vehiculo-card">
                    <div class="vehiculo-info">
                        <div class="vehiculo-img">
                            ${v.imagen && v.imagen.startsWith('http')
                                ? `<img src="${v.imagen}" style="width:100%; height:100%; object-fit:cover; border-radius:10px;">`
                                : `<i class="fas fa-bicycle"></i>`}
                        </div>
                        <div class="vehiculo-detalles">
                            <h3>${v.nombre}</h3>
                            <div class="precio">$${v.precio_minuto} COP / min</div>
                            <div class="${disponible ? 'disponibilidad' : 'disponibilidad agotado'}">
                                <i class="fas ${disponible ? 'fa-check-circle' : 'fa-times-circle'}"></i>
                                Disponibles: ${v.disponibles || 0}
                            </div>
                        </div>
                    </div>
                    <button class="btn-ver" ${!disponible ? 'disabled' : ''} onclick="irAAlquilar('${v.id}')">
                        ${disponible ? 'Ver' : 'Agotado'}
                    </button>
                </div>
            `;
        });
    } catch (error) {
        contenedor.innerHTML = `<p style="text-align:center; color:red;">Error: ${error.message}</p>`;
    }
}

window.irAAlquilar = (id) => {
    window.location.href = `alquiler.html?id=${id}`;
};

window.cerrarSesion = async () => {
    const { signOut } = await import('https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js');
    await signOut(auth);
    localStorage.removeItem('usuarioLogueado');
    window.location.href = 'index.html';
};