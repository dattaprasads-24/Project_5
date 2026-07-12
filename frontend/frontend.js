// 1. Fetch all employees from the server database backend layer
async function fetchEmployees() {
    try {
        const response = await fetch('/api/employees');
        const employees = await response.json();
        const list = document.getElementById('employeeList');
        list.innerHTML = '';
        
        employees.forEach(emp => {
            const li = document.createElement('li');
            li.textContent = `${emp.name} - ${emp.role} (ID: ${emp.id})`;
            list.appendChild(li);
        });
    } catch (error) {
        console.error("Error fetching employees dynamic data layer:", error);
    }
}

// 2. Add new employee entry to database via POST API execution trigger
async function addEmployee() {
    const name = document.getElementById('empName').value;
    const role = document.getElementById('empRole').value;

    if (!name || !role) {
        alert("Please fill in all fields!");
        return;
    }

    try {
        const response = await fetch('/api/employees', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ name, role })
        });

        if (response.ok) {
            document.getElementById('empName').value = '';
            document.getElementById('empRole').value = '';
            fetchEmployees(); // Refresh the dynamic listing page upon successful insertion
        }
    } catch (error) {
        console.error("Error inserting employee log metrics configuration:", error);
    }
}

// Load the complete data list immediately when window elements render completely
window.onload = fetchEmployees;
