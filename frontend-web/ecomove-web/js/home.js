const API_BASE = 'http://localhost:8080';

// 1. Datos del usuario
const nombreGuardado = localStorage.getItem('usuarioNombre') || 'Usuario EcoMove';
document.getElementById('nombre-usuario').textContent = nombreGuardado;
document.getElementById('nombre-usuario-header').textContent = nombreGuardado;
document.getElementById('avatar-inicial').textContent = nombreGuardado.charAt(0).toUpperCase();

// 2. Inicializar Google Maps
let map;
function initMap() {
    const ubicacionActual = { lat: 7.1049, lng: -73.1239 };
    map = new google.maps.Map(document.getElementById('map'), {
        center: ubicacionActual, zoom: 15, mapTypeControl: false, streetViewControl: false, fullscreenControl: true,
        styles: [{ featureType: 'poi', stylers: [{ visibility: 'off' }] }, { featureType: 'transit', stylers: [{ visibility: 'off' }] }]
    });
    new google.maps.Marker({
        position: ubicacionActual, map: map, title: 'Tu ubicación',
        icon: { url: 'data:image/svg+xml;utf8,<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 24 24" fill="%234CAF50"><path d="M12 2C8.13 2 5 5.13 5 9c0 5.25 7 13 7 13s7-7.75 7-13c0-3.87-3.13-7-7-7zm0 9.5c-1.38 0-2.5-1.12-2.5-2.5s1.12-2.5 2.5-2.5 2.5 1.12 2.5 2.5-1.12 2.5-2.5 2.5z"/></svg>', scaledSize: new google.maps.Size(40, 40) }
    });
}

// 3. Cargar vehículos
let todosLosVehiculos = [];
async function cargarVehiculos() {
    const listaHTML = document.getElementById('lista-vehiculos');
    const contador = document.getElementById('contador-resultados');
    try {
        const respuesta = await fetch(`${API_BASE}/api/vehiculos`);
        if (!respuesta.ok) throw new Error("Error en la petición");
        todosLosVehiculos = await respuesta.json();
        contador.textContent = `${todosLosVehiculos.length} resultados`;
        renderizarVehiculos(todosLosVehiculos);
    } catch (error) {
        console.error(error);
        listaHTML.innerHTML = `<p style="color: #dc3545; text-align: center; padding: 20px;">Error al conectar con Spring.</p>`;
        contador.textContent = "0 resultados";
    }
}

function renderizarVehiculos(vehiculos) {
    const listaHTML = document.getElementById('lista-vehiculos');
    listaHTML.innerHTML = '';
    if (vehiculos.length === 0) {
        listaHTML.innerHTML = `<p style="color: #888; text-align: center; padding: 20px;">No se encontraron vehículos.</p>`;
        return;
    }
    vehiculos.forEach(vehiculo => {
        const hayStock = vehiculo.disponibles > 0;
        const claseDisp = hayStock ? 'disponibilidad' : 'disponibilidad agotado';
        const textoDisp = hayStock ? `Disponibles: ${vehiculo.disponibles}` : 'Agotado';
        let icono = 'fa-bicycle';
        if (vehiculo.nombre.includes('Scooter')) icono = 'fa-scooter';
        if (vehiculo.nombre.includes('Moto')) icono = 'fa-motorcycle';

        const card = document.createElement('div');
        card.className = 'vehiculo-card';
        card.innerHTML = `
            <div class="vehiculo-info">
                <div class="vehiculo-img"><i class="fas ${icono}"></i></div>
                <div class="vehiculo-detalles">
                    <h3>${vehiculo.nombre}</h3>
                    <div class="precio">$${vehiculo.precio_minuto} COP / min</div>
                    <div class="${claseDisp}"><i class="fas ${hayStock ? 'fa-check-circle' : 'fa-times-circle'}"></i> ${textoDisp}</div>
                </div>
            </div>
            <button class="btn-ver" ${!hayStock ? 'disabled' : ''} onclick="irAAlquilar('${vehiculo.id}')">Ver</button>
        `;
        listaHTML.appendChild(card);
    });
}

// 4. Buscador
document.getElementById('buscador').addEventListener('input', (e) => {
    const texto = e.target.value.toLowerCase();
    const filtrados = todosLosVehiculos.filter(v => v.nombre.toLowerCase().includes(texto));
    document.getElementById('contador-resultados').textContent = `${filtrados.length} resultados`;
    renderizarVehiculos(filtrados);
});

// 5. Navegación (Rutas corregidas desde js/ hacia html/)
function irAAlquilar(id) { window.location.href = `../html/alquiler.html?id=${id}`; }
function cerrarSesion() {
    if (confirm('¿Cerrar sesión?')) { localStorage.clear(); window.location.href = '../html/index.html'; }
}

// Ejecutar carga al iniciar
window.addEventListener('DOMContentLoaded', cargarVehiculos);