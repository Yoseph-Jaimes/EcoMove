import { auth, apiFetch } from './api.js';
import { onAuthStateChanged } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js';

onAuthStateChanged(auth, (user) => {
    if (!user) {
        window.location.href = 'index.html';
        return;
    }
    cargarSolicitudes();
});

async function cargarSolicitudes() {
    const contenedor = document.getElementById('lista-solicitudes');
    try {
        const res = await apiFetch('/api/admin/solicitudes?estado=pendiente');
        const solicitudes = await res.json();

        if (solicitudes.length === 0) {
            contenedor.innerHTML = '<p style="text-align:center; color:#888;">No hay solicitudes pendientes</p>';
            return;
        }

        contenedor.innerHTML = '';
        solicitudes.forEach(sol => {
            contenedor.innerHTML += `
                <div class="card-item">
                    <div class="item-info">
                        <h4>${sol.nombre_empresa || sol.nombre}</h4>
                        <p>NIT: ${sol.nit} | Email: ${sol.email}</p>
                        <p>Teléfono: ${sol.telefono}</p>
                    </div>
                    <div class="acciones">
                        <button class="btn-aprobar" onclick="aprobarSolicitud('${sol.id}')">Aprobar</button>
                        <button class="btn-rechazar" onclick="rechazarSolicitud('${sol.id}')">Rechazar</button>
                    </div>
                </div>
            `;
        });
    } catch (error) {
        contenedor.innerHTML = `<p style="text-align:center; color:red;">Error: ${error.message}</p>`;
    }
}

window.aprobarSolicitud = async (id) => {
    try {
        await apiFetch(`/api/admin/solicitudes/${id}/aprobar`, { method: 'POST' });
        alert('Solicitud aprobada');
        cargarSolicitudes();
    } catch (e) { alert('Error: ' + e.message); }
};

window.rechazarSolicitud = async (id) => {
    try {
        await apiFetch(`/api/admin/solicitudes/${id}/rechazar`, { method: 'POST' });
        alert('Solicitud rechazada');
        cargarSolicitudes();
    } catch (e) { alert('Error: ' + e.message); }
};