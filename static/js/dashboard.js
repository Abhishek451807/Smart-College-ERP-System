document.addEventListener("DOMContentLoaded", function() {
    // Sidebar toggle logic for mobile
    const sidebarToggle = document.getElementById('sidebarToggle');
    const sidebar = document.getElementById('sidebar');
    
    if (sidebarToggle && sidebar) {
        sidebarToggle.addEventListener('click', function() {
            sidebar.classList.toggle('show');
        });
    }

    // Animated Counters for statistics
    const counters = document.querySelectorAll('.counter-animate');
    const speed = 200; // lower is slower

    counters.forEach(counter => {
        const updateCount = () => {
            const target = +counter.getAttribute('data-target');
            // If there's a specific inner text value that is heavily formatted (like currency), we just animate raw numbers
            let countStr = counter.innerText.replace(/[^0-9.]/g, '');
            const count = +countStr || 0;
            const inc = target / speed;

            if (count < target) {
                // Determine if decimal formatting is needed (like for GPA)
                if(target % 1 !== 0) {
                    counter.innerText = (count + inc).toFixed(1);
                } else {
                    counter.innerText = Math.ceil(count + inc);
                }
                setTimeout(updateCount, 10);
            } else {
                // ensure precise final float or int
                if(target % 1 !== 0) {
                     counter.innerText = target.toFixed(1);
                } else {
                     counter.innerText = target;
                }
                
                // reattach any prefix/suffix from original element if desired, handled in HTML directly instead
            }
        };

        if (counter.getAttribute('data-target')) {
            updateCount();
        }
    });
});
