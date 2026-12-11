import { auth, apiFetch } from './api.js';
import { onAuthStateChanged } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js';

onAuthStateChanged(auth, async (user) => {
    if (!user) {
        window.location.href = 'index.html';
        return;
    }
    await cargarEmpresa();
});

async function cargarEmpresa() {
    try {
        const resPerfil = await apiFetch('/api/empresa/perfil');
        const empresa = await resPerfil.json();
        document.getElementById('nombre-empresa').textContent = empresa.nombre || 'Mi Empresa';
        document.getElementById('nombre-empresa-banner').textContent = empresa.nombre || 'Mi Empresa';
        document.getElementById('avatar-inicial').textContent = (empresa.nombre || 'E').charAt(0).toUpperCase();

        const resVeh = await apiFetch('/api/empresa/vehiculos');
        const vehiculos = await resVeh.json();
        document.getElementById('emp-vehiculos').innerText = vehiculos.length;

        const cont = document.getElementById('lista-vehiculos-empresa');
        cont.innerHTML = '';
        if (vehiculos.length === 0) {
            cont.innerHTML = `<p style="text-align:center; color:#888; padding:20px;">No tienes vehículos registrados.</p>`;
        } else {
            vehiculos.forEach(v => {
                const imgHTML = v.imagen
                    ? `<img src="${v.imagen}" style="width:100%; height:100%; object-fit:cover; border-radius:10px;">`
                    : `<i class="fas fa-bicycle"></i>`;
                cont.innerHTML += `
                    <div class="empresa-vehiculo-card">
                        <div class="empresa-vehiculo-img">${imgHTML}</div>
                        <div class="empresa-vehiculo-info">
                            <h3>${v.nombre}</h3>
                            <div class="precio">$${v.precio_minuto || 0} COP/min</div>
                            <div style="font-size:0.8rem; color:#888;">
                                Estado: ${v.estado || '-'} | Disponibles: ${v.disponibles || 0} | Batería: ${v.bateria || 0}%
                            </div>
                        </div>
                    </div>`;
            });
        }
    } catch (error) {
        console.error("Error cargando empresa:", error);
        alert('Error al cargar datos: ' + error.message);
    }
}

window.toggleDarkMode = () => {
    document.body.classList.toggle('dark-mode');
};

window.cerrarSesion = async () => {
    const { signOut } = await import('https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js');
    await signOut(auth);
    localStorage.removeItem('usuarioLogueado');
    window.location.href = 'index.html';
};