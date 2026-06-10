/* ============================================
   SMART COLLEGE ERP - PREMIUM JAVASCRIPT
   ============================================ */

document.addEventListener('DOMContentLoaded', function() {
    // Initialize all components
    initSidebar();
    initThemeToggle();
    initLiveClock();
    initAnimations();
    initCharts();
    initDropdowns();
    initSearch();
    initCounters();
});

/* ============================================
   SIDEBAR FUNCTIONALITY
   ============================================ */

function initSidebar() {
    const menuToggle = document.querySelector('.menu-toggle');
    const sidebar = document.querySelector('.sidebar');
    const mainContent = document.querySelector('.main-content');
    
    if (menuToggle && sidebar) {
        menuToggle.addEventListener('click', function() {
            sidebar.classList.toggle('show');
            mainContent.classList.toggle('sidebar-open');
        });
        
        // Close sidebar when clicking outside on mobile
        document.addEventListener('click', function(e) {
            if (window.innerWidth <= 1200) {
                if (!sidebar.contains(e.target) && !menuToggle.contains(e.target)) {
                    sidebar.classList.remove('show');
                    mainContent.classList.remove('sidebar-open');
                }
            }
        });
    }
    
    // Active menu item highlighting
    const currentPath = window.location.pathname;
    document.querySelectorAll('.sidebar-menu a').forEach(link => {
        if (link.getAttribute('href') === currentPath) {
            link.classList.add('active');
        }
    });
}

/* ============================================
   DARK/LIGHT MODE TOGGLE
   ============================================ */

function initThemeToggle() {
    const themeToggle = document.querySelector('.theme-toggle');
    const savedTheme = localStorage.getItem('theme') || 'light';
    
    // Apply saved theme
    document.documentElement.setAttribute('data-theme', savedTheme);
    updateThemeIcon(savedTheme);
    
    if (themeToggle) {
        themeToggle.addEventListener('click', function() {
            const currentTheme = document.documentElement.getAttribute('data-theme');
            const newTheme = currentTheme === 'dark' ? 'light' : 'dark';
            
            document.documentElement.setAttribute('data-theme', newTheme);
            localStorage.setItem('theme', newTheme);
            updateThemeIcon(newTheme);
            
            // Update charts if exists
            if (typeof updateChartsTheme === 'function') {
                updateChartsTheme(newTheme);
            }
        });
    }
}

function updateThemeIcon(theme) {
    const themeToggle = document.querySelector('.theme-toggle');
    if (themeToggle) {
        const icon = themeToggle.querySelector('i') || themeToggle;
        if (theme === 'dark') {
            icon.className = 'fas fa-sun';
        } else {
            icon.className = 'fas fa-moon';
        }
    }
}

/* ============================================
   LIVE CLOCK
   ============================================ */

function initLiveClock() {
    const clockElement = document.querySelector('.live-clock');
    
    if (clockElement) {
        function updateClock() {
            const now = new Date();
            const options = { 
                weekday: 'short', 
                hour: '2-digit', 
                minute: '2-digit',
                hour12: true 
            };
            clockElement.textContent = now.toLocaleTimeString('en-US', options);
        }
        
        updateClock();
        setInterval(updateClock, 1000);
    }
}

/* ============================================
   ANIMATIONS
   ============================================ */

function initAnimations() {
    // Intersection Observer for scroll animations
    const observerOptions = {
        threshold: 0.1,
        rootMargin: '0px 0px -50px 0px'
    };
    
    const observer = new IntersectionObserver((entries) => {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.classList.add('animate-fade-in');
                observer.unobserve(entry.target);
            }
        });
    }, observerOptions);
    
    // Observe elements with animation classes
    document.querySelectorAll('.stat-card, .widget-card, .welcome-banner').forEach(el => {
        el.style.opacity = '0';
        observer.observe(el);
    });
}

/* ============================================
   CHARTS CONFIGURATION
   ============================================ */

function initCharts() {
    // Chart.js default configuration
    Chart.defaults.font.family = "'Inter', sans-serif";
    Chart.defaults.color = '#64748b';
    
    // Get theme
    const isDark = document.documentElement.getAttribute('data-theme') === 'dark';
    const textColor = isDark ? '#94a3b8' : '#64748b';
    const gridColor = isDark ? '#334155' : '#e2e8f0';
    
    // Update global defaults
    Chart.defaults.color = textColor;
    
    // Initialize charts if canvas elements exist
    initMarksChart();
    initFeesChart();
    initAttendanceChart();
    initGPAChart();
}

function initMarksChart() {
    const ctx = document.getElementById('marksChart');
    if (!ctx) return;
    
    const marksData = getChartData('marks-data');
    
    new Chart(ctx, {
        type: 'bar',
        data: {
            labels: marksData.labels,
            datasets: [{
                label: 'Marks',
                data: marksData.data,
                backgroundColor: [
                    'rgba(67, 97, 238, 0.8)',
                    'rgba(124, 58, 237, 0.8)',
                    'rgba(16, 185, 129, 0.8)',
                    'rgba(245, 158, 11, 0.8)',
                    'rgba(239, 68, 68, 0.8)'
                ],
                borderRadius: 8,
                borderSkipped: false,
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: { display: false }
            },
            scales: {
                y: {
                    beginAtZero: true,
                    max: 100,
                    grid: { color: 'rgba(0,0,0,0.05)' }
                },
                x: {
                    grid: { display: false }
                }
            }
        }
    });
}

function initFeesChart() {
    const ctx = document.getElementById('feesChart');
    if (!ctx) return;
    
    const feesData = getChartData('fees-data');
    
    new Chart(ctx, {
        type: 'doughnut',
        data: {
            labels: ['Paid', 'Pending'],
            datasets: [{
                data: [feesData.paid, feesData.pending],
                backgroundColor: [
                    'rgba(16, 185, 129, 0.9)',
                    'rgba(239, 68, 68, 0.9)'
                ],
                borderWidth: 0,
                cutout: '70%'
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: { display: false }
            }
        }
    });
}

function initAttendanceChart() {
    const ctx = document.getElementById('attendanceChart');
    if (!ctx) return;
    
    const attData = getChartData('att-data');
    
    new Chart(ctx, {
        type: 'line',
        data: {
            labels: attData.labels,
            datasets: [{
                label: 'Attendance %',
                data: attData.data,
                borderColor: 'rgba(67, 97, 238, 1)',
                backgroundColor: 'rgba(67, 97, 238, 0.1)',
                fill: true,
                tension: 0.4,
                pointRadius: 4,
                pointBackgroundColor: 'rgba(67, 97, 238, 1)',
                pointBorderColor: '#fff',
                pointBorderWidth: 2
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: { display: false }
            },
            scales: {
                y: {
                    beginAtZero: false,
                    min: 60,
                    max: 100,
                    grid: { color: 'rgba(0,0,0,0.05)' }
                },
                x: {
                    grid: { display: false }
                }
            }
        }
    });
}

function initGPAChart() {
    const ctx = document.getElementById('gpaChart');
    if (!ctx) return;
    
    new Chart(ctx, {
        type: 'line',
        data: {
            labels: ['Sem 1', 'Sem 2', 'Sem 3', 'Sem 4', 'Sem 5', 'Sem 6'],
            datasets: [{
                label: 'GPA',
                data: [7.5, 8.0, 7.8, 8.2, 8.5, 8.7],
                borderColor: 'rgba(124, 58, 237, 1)',
                backgroundColor: 'rgba(124, 58, 237, 0.1)',
                fill: true,
                tension: 0.4,
                pointRadius: 4,
                pointBackgroundColor: 'rgba(124, 58, 237, 1)',
                pointBorderColor: '#fff',
                pointBorderWidth: 2
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: { display: false }
            },
            scales: {
                y: {
                    beginAtZero: false,
                    min: 6,
                    max: 10,
                    grid: { color: 'rgba(0,0,0,0.05)' }
                },
                x: {
                    grid: { display: false }
                }
            }
        }
    });
}

function getChartData(scriptId) {
    const script = document.getElementById(scriptId);
    if (script) {
        try {
            return JSON.parse(script.textContent);
        } catch (e) {
            console.error('Error parsing chart data:', e);
        }
    }
    return { labels: [], data: [], paid: 0, pending: 0 };
}

function updateChartsTheme(theme) {
    // Update chart colors when theme changes
    const isDark = theme === 'dark';
    const textColor = isDark ? '#94a3b8' : '#64748b';
    
    Chart.defaults.color = textColor;
    
    // Re-render charts would require destroying and recreating
    // This is a simplified implementation
}

/* ============================================
   DROPDOWN MENUS
   ============================================ */

function initDropdowns() {
    // Profile dropdown
    const profileDropdown = document.querySelector('.profile-dropdown');
    if (profileDropdown) {
        profileDropdown.addEventListener('click', function(e) {
            e.stopPropagation();
            this.classList.toggle('active');
        });
    }
    
    // Close dropdowns when clicking outside
    document.addEventListener('click', function() {
        document.querySelectorAll('.profile-dropdown').forEach(dropdown => {
            dropdown.classList.remove('active');
        });
    });
}

/* ============================================
   SEARCH FUNCTIONALITY
   ============================================ */

function initSearch() {
    const searchInput = document.querySelector('.navbar-search input');
    
    if (searchInput) {
        searchInput.addEventListener('input', debounce(function(e) {
            const query = e.target.value.trim();
            if (query.length >= 2) {
                performSearch(query);
            }
        }, 300));
    }
}

function performSearch(query) {
    // Implement global search functionality
    console.log('Searching for:', query);
    // This would typically make an AJAX call to Django
}

/* ============================================
   NUMBER COUNTER ANIMATION
   ============================================ */

function initCounters() {
    const counters = document.querySelectorAll('.counter-animate');
    
    if (counters.length > 0) {
        const observer = new IntersectionObserver((entries) => {
            entries.forEach(entry => {
                if (entry.isIntersecting) {
                    animateCounter(entry.target);
                    observer.unobserve(entry.target);
                }
            });
        }, { threshold: 0.5 });
        
        counters.forEach(counter => observer.observe(counter));
    }
}

function animateCounter(element) {
    const target = parseFloat(element.dataset.target);
    const duration = 1500;
    const start = 0;
    const startTime = performance.now();
    
    function update(currentTime) {
        const elapsed = currentTime - startTime;
        const progress = Math.min(elapsed / duration, 1);
        
        // Easing function
        const easeOut = 1 - Math.pow(1 - progress, 3);
        const current = start + (target - start) * easeOut;
        
        // Format number
        if (Number.isInteger(target)) {
            element.textContent = Math.round(current);
        } else {
            element.textContent = current.toFixed(1);
        }
        
        if (progress < 1) {
            requestAnimationFrame(update);
        }
    }
    
    requestAnimationFrame(update);
}

/* ============================================
   UTILITY FUNCTIONS
   ============================================ */

function debounce(func, wait) {
    let timeout;
    return function executedFunction(...args) {
        const later = () => {
            clearTimeout(timeout);
            func(...args);
        };
        clearTimeout(timeout);
        timeout = setTimeout(later, wait);
    };
}

function formatCurrency(amount) {
    return new Intl.NumberFormat('en-IN', {
        style: 'currency',
        currency: 'INR',
        minimumFractionDigits: 0
    }).format(amount);
}

function formatDate(dateString) {
    const options = { year: 'numeric', month: 'short', day: 'numeric' };
    return new Date(dateString).toLocaleDateString('en-US', options);
}

function formatTime(dateString) {
    const options = { hour: '2-digit', minute: '2-digit' };
    return new Date(dateString).toLocaleTimeString('en-US', options);
}

/* ============================================
   EXPORT FUNCTIONALITY
   ============================================ */

function exportToPDF(elementId, filename) {
    // Using html2pdf.js or similar library
    const element = document.getElementById(elementId);
    if (element) {
        const opt = {
            margin: 10,
            filename: filename,
            image: { type: 'jpeg', quality: 0.98 },
            html2canvas: { scale: 2 },
            jsPDF: { unit: 'mm', format: 'a4', orientation: 'portrait' }
        };
        // html2pdf().set(opt).from(element).save();
        console.log('PDF export initiated for:', elementId);
    }
}

function exportToExcel(tableId, filename) {
    // Using SheetJS or similar library
    const table = document.getElementById(tableId);
    if (table) {
        console.log('Excel export initiated for:', tableId);
    }
}

/* ============================================
   NOTIFICATION HANDLING
   ============================================ */

function showNotification(message, type = 'info') {
    const notification = document.createElement('div');
    notification.className = `notification notification-${type}`;
    notification.innerHTML = `
        <div class="notification-content">
            <i class="fas fa-${getNotificationIcon(type)}"></i>
            <span>${message}</span>
        </div>
    `;
    
    document.body.appendChild(notification);
    
    // Trigger animation
    setTimeout(() => notification.classList.add('show'), 10);
    
    // Remove after delay
    setTimeout(() => {
        notification.classList.remove('show');
        setTimeout(() => notification.remove(), 300);
    }, 3000);
}

function getNotificationIcon(type) {
    const icons = {
        success: 'check-circle',
        error: 'exclamation-circle',
        warning: 'exclamation-triangle',
        info: 'info-circle'
    };
    return icons[type] || 'info-circle';
}

/* ============================================
   FORM VALIDATION
   ============================================ */

function validateForm(formId) {
    const form = document.getElementById(formId);
    if (!form) return true;
    
    let isValid = true;
    form.querySelectorAll('[required]').forEach(field => {
        if (!field.value.trim()) {
            field.classList.add('is-invalid');
            isValid = false;
        } else {
            field.classList.remove('is-invalid');
        }
    });
    
    return isValid;
}

/* ============================================
   PAGINATION
   ============================================ */

function goToPage(pageNumber) {
    // Handle pagination
    console.log('Navigating to page:', pageNumber);
}

/* ============================================
   FILE UPLOAD PREVIEW
   ============================================ */

function initFileUpload() {
    const fileInputs = document.querySelectorAll('input[type="file"]');
    
    fileInputs.forEach(input => {
        input.addEventListener('change', function(e) {
            const file = e.target.files[0];
            if (file) {
                const preview = document.querySelector(`#${input.id}-preview`);
                if (preview && file.type.startsWith('image/')) {
                    const reader = new FileReader();
                    reader.onload = function(e) {
                        preview.src = e.target.result;
                        preview.classList.remove('d-none');
                    };
                    reader.readAsDataURL(file);
                }
            }
        });
    });
}

/* ============================================
   TABLE SORTING
   ============================================ */

function sortTable(tableId, columnIndex) {
    const table = document.getElementById(tableId);
    if (!table) return;
    
    const tbody = table.querySelector('tbody');
    const rows = Array.from(tbody.querySelectorAll('tr'));
    
    rows.sort((a, b) => {
        const aText = a.cells[columnIndex].textContent.trim();
        const bText = b.cells[columnIndex].textContent.trim();
        
        return aText.localeCompare(bText);
    });
    
    tbody.append(...rows);
}

/* ============================================
   TABLE FILTERING
   ============================================ */

function filterTable(tableId, searchTerm) {
    const table = document.getElementById(tableId);
    if (!table) return;
    
    const rows = table.querySelectorAll('tbody tr');
    const term = searchTerm.toLowerCase();
    
    rows.forEach(row => {
        const text = row.textContent.toLowerCase();
        row.style.display = text.includes(term) ? '' : 'none';
    });
}

/* ============================================
   MODAL HANDLING
   ============================================ */

function openModal(modalId) {
    const modal = document.getElementById(modalId);
    if (modal) {
        modal.classList.add('show');
        document.body.style.overflow = 'hidden';
    }
}

function closeModal(modalId) {
    const modal = document.getElementById(modalId);
    if (modal) {
        modal.classList.remove('show');
        document.body.style.overflow = '';
    }
}

// Close modal on escape key
document.addEventListener('keydown', function(e) {
    if (e.key === 'Escape') {
        document.querySelectorAll('.modal.show').forEach(modal => {
            modal.classList.remove('show');
        });
        document.body.style.overflow = '';
    }
});

/* ============================================
   TOAST NOTIFICATIONS
   ============================================ */

function showToast(message, duration = 3000) {
    const toast = document.createElement('div');
    toast.className = 'toast-notification';
    toast.innerHTML = `
        <div class="toast-content">
            <i class="fas fa-check-circle text-success"></i>
            <span>${message}</span>
        </div>
    `;
    
    const container = document.querySelector('.toast-container') || createToastContainer();
    container.appendChild(toast);
    
    setTimeout(() => toast.classList.add('show'), 10);
    setTimeout(() => {
        toast.classList.remove('show');
        setTimeout(() => toast.remove(), 300);
    }, duration);
}

function createToastContainer() {
    const container = document.createElement('div');
    container.className = 'toast-container';
    document.body.appendChild(container);
    return container;
}

/* ============================================
   KEYBOARD SHORTCUTS
   ============================================ */

document.addEventListener('keydown', function(e) {
    // Ctrl/Cmd + K for search
    if ((e.ctrlKey || e.metaKey) && e.key === 'k') {
        e.preventDefault();
        const searchInput = document.querySelector('.navbar-search input');
        if (searchInput) searchInput.focus();
    }
    
    // Ctrl/Cmd + D for dark mode toggle
    if ((e.ctrlKey || e.metaKey) && e.key === 'd') {
        e.preventDefault();
        document.querySelector('.theme-toggle')?.click();
    }
});

/* ============================================
   INITIALIZE ADDITIONAL FEATURES
   ============================================ */

initFileUpload();

// Add CSS for notifications and toasts
const style = document.createElement('style');
style.textContent = `
    .notification {
        position: fixed;
        top: 24px;
        right: 24px;
        background: white;
        border-radius: 12px;
        padding: 16px 24px;
        box-shadow: 0 10px 40px rgba(0,0,0,0.15);
        transform: translateX(120%);
        transition: transform 0.3s ease;
        z-index: 9999;
    }
    
    .notification.show {
        transform: translateX(0);
    }
    
    .notification-content {
        display: flex;
        align-items: center;
        gap: 12px;
    }
    
    .notification-content i {
        font-size: 1.25rem;
    }
    
    .toast-container {
        position: fixed;
        bottom: 24px;
        right: 24px;
        display: flex;
        flex-direction: column;
        gap: 12px;
        z-index: 9999;
    }
    
    .toast-notification {
        background: white;
        border-radius: 12px;
        padding: 14px 20px;
        box-shadow: 0 4px 20px rgba(0,0,0,0.1);
        transform: translateX(120%);
        transition: transform 0.3s ease;
    }
    
    .toast-notification.show {
        transform: translateX(0);
    }
    
    .toast-content {
        display: flex;
        align-items: center;
        gap: 10px;
    }
    
    [data-theme="dark"] .notification,
    [data-theme="dark"] .toast-notification {
        background: #1e293b;
        color: #f1f5f9;
    }
`;
document.head.appendChild(style);