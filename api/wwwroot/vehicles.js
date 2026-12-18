// Simple JavaScript for managing Vehicles via the ASP.NET Core API.
const API_BASE = "/api";

let currentPage = 1;
const pageSize = 10;
let totalPages = 1;
let showingDeleted = false;
let activeCustomers = [];

// Safely escape text before placing it into HTML strings.
function escapeHtml(text) {
  if (text === null || text === undefined) return "";
  return String(text)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

// Show or clear error messages in red above the form.
function showError(msg) {
  document.getElementById("errorMsg").textContent = msg || "";
}

// Read JSON error message returned by the API.
async function getApiError(response) {
  try {
    const data = await response.json();
    return data.error || data.title || "Request failed.";
  } catch {
    return "Request failed (HTTP " + response.status + ").";
  }
}

// Load all active dealers and customers for the dropdown menus.
async function loadDropdowns() {
  const [dealersRes, customersRes] = await Promise.all([
    fetch(API_BASE + "/dealers?all=true"),
    fetch(API_BASE + "/customers?all=true")
  ]);

  if (dealersRes.ok) {
    const dealersData = await dealersRes.json();
    const dealerSelect = document.getElementById("dealerId");
    dealerSelect.innerHTML = '<option value="">-- Select Dealer --</option>';
    for (const d of dealersData.items) {
      const opt = document.createElement("option");
      opt.value = d.dealerId;
      opt.textContent = d.dealerName + " (" + d.city + ")";
      dealerSelect.appendChild(opt);
    }
  }

  if (customersRes.ok) {
    const customersData = await customersRes.json();
    activeCustomers = customersData.items || [];
    const customerSelect = document.getElementById("customerId");
    customerSelect.innerHTML = '<option value="">-- None --</option>';
    for (const c of activeCustomers) {
      const opt = document.createElement("option");
      opt.value = c.customerId;
      opt.textContent = c.fullName;
      customerSelect.appendChild(opt);
    }
  }
}

// Build the <option> HTML list for the per-row Sell customer dropdown.
function buildCustomerOptionsHtml() {
  let html = '<option value="">-- Buyer --</option>';
  for (const c of activeCustomers) {
    html += '<option value="' + c.customerId + '">' + escapeHtml(c.fullName) + '</option>';
  }
  return html;
}

// Load active vehicles for the current search text and page number.
async function loadVehicles() {
  showError("");
  const search = document.getElementById("searchInput").value.trim();
  const url = API_BASE + "/vehicles?search=" + encodeURIComponent(search) +
    "&page=" + currentPage + "&pageSize=" + pageSize;

  const response = await fetch(url);
  if (!response.ok) {
    showError(await getApiError(response));
    return;
  }

  const data = await response.json();
  totalPages = data.totalPages || 1;
  if (currentPage > totalPages) {
    currentPage = totalPages;
  }

  const tbody = document.getElementById("vehiclesBody");
  tbody.innerHTML = "";

  if (!data.items || data.items.length === 0) {
    tbody.innerHTML = '<tr><td colspan="14">No vehicles found.</td></tr>';
  } else {
    const customerOptions = buildCustomerOptionsHtml();
    for (const v of data.items) {
      const tr = document.createElement("tr");
      const sellControls = v.status === "Available"
        ? '<select id="sellCust_' + v.vehicleId + '">' + customerOptions + '</select> ' +
          '<button type="button" onclick="sellVehicle(' + v.vehicleId + ')">Sell</button>'
        : "";

      tr.innerHTML =
        "<td>" + v.vehicleId + "</td>" +
        "<td>" + escapeHtml(v.vin) + "</td>" +
        "<td>" + escapeHtml(v.dealerName) + "</td>" +
        "<td>" + escapeHtml(v.customerName || "-") + "</td>" +
        "<td>" + escapeHtml(v.make) + "</td>" +
        "<td>" + escapeHtml(v.model) + "</td>" +
        "<td>" + v.year + "</td>" +
        "<td>" + escapeHtml(v.color) + "</td>" +
        "<td>" + escapeHtml(v.fuelType) + "</td>" +
        "<td>" + v.mileage + "</td>" +
        "<td>$" + Number(v.price).toFixed(2) + "</td>" +
        "<td>" + escapeHtml(v.status) + "</td>" +
        "<td>" + escapeHtml(v.updatedAt ? v.updatedAt.slice(0, 19).replace("T", " ") : "") + "</td>" +
        "<td>" +
          '<button type="button" onclick="editVehicle(' + v.vehicleId + ')">Edit</button> ' +
          '<button type="button" onclick="deleteVehicle(' + v.vehicleId + ')">Delete</button> ' +
          '<button type="button" onclick="updatePrice(' + v.vehicleId + ', ' + v.price + ')">Update Price</button> ' +
          sellControls +
        "</td>";

      tbody.appendChild(tr);
    }
  }

  document.getElementById("pageInfo").textContent =
    "Page " + currentPage + " of " + totalPages + " (Total: " + data.totalCount + ")";
  document.getElementById("prevBtn").disabled = currentPage <= 1;
  document.getElementById("nextBtn").disabled = currentPage >= totalPages;
}

// Save (Add or Update) a vehicle when the form is submitted.
async function saveVehicle(event) {
  event.preventDefault();
  showError("");

  const id = document.getElementById("vehicleId").value;
  const customerVal = document.getElementById("customerId").value;

  const payload = {
    vin: document.getElementById("vin").value.trim(),
    dealerId: Number(document.getElementById("dealerId").value),
    customerId: customerVal ? Number(customerVal) : null,
    make: document.getElementById("make").value.trim(),
    model: document.getElementById("model").value.trim(),
    year: Number(document.getElementById("year").value),
    color: document.getElementById("color").value.trim(),
    fuelType: document.getElementById("fuelType").value,
    mileage: Number(document.getElementById("mileage").value),
    price: Number(document.getElementById("price").value),
    status: document.getElementById("status").value
  };

  const url = id ? API_BASE + "/vehicles/" + id : API_BASE + "/vehicles";
  const method = id ? "PUT" : "POST";

  const response = await fetch(url, {
    method: method,
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload)
  });

  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert(id ? "Vehicle updated!" : "Vehicle added!");
  clearForm();
  await loadVehicles();
}

// Fill the form with an existing vehicle's data for editing.
async function editVehicle(id) {
  showError("");
  const response = await fetch(API_BASE + "/vehicles/" + id);
  if (!response.ok) {
    showError(await getApiError(response));
    return;
  }

  const v = await response.json();
  document.getElementById("formTitle").textContent = "Edit Vehicle #" + v.vehicleId;
  document.getElementById("vehicleId").value = v.vehicleId;
  document.getElementById("vin").value = v.vin;
  document.getElementById("dealerId").value = v.dealerId;
  document.getElementById("customerId").value = v.customerId || "";
  document.getElementById("make").value = v.make;
  document.getElementById("model").value = v.model;
  document.getElementById("year").value = v.year;
  document.getElementById("color").value = v.color;
  document.getElementById("fuelType").value = v.fuelType;
  document.getElementById("mileage").value = v.mileage;
  document.getElementById("price").value = v.price;
  document.getElementById("status").value = v.status;
  window.scrollTo(0, 0);
}

// Reset the Add/Edit form back to empty Add mode.
function clearForm() {
  document.getElementById("formTitle").textContent = "Add Vehicle";
  document.getElementById("vehicleForm").reset();
  document.getElementById("vehicleId").value = "";
  document.getElementById("year").value = "2024";
  document.getElementById("mileage").value = "0";
}

// Soft delete a vehicle after user confirmation.
async function deleteVehicle(id) {
  if (!confirm("Are you sure you want to delete vehicle #" + id + "?")) {
    return;
  }

  const response = await fetch(API_BASE + "/vehicles/" + id, { method: "DELETE" });
  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert("Vehicle deleted.");
  await loadVehicles();
  if (showingDeleted) await loadDeletedVehicles();
}

// Prompt for a new price and call PATCH /api/vehicles/{id}/price.
async function updatePrice(id, currentPrice) {
  const input = prompt("Enter new price for vehicle #" + id + ":", currentPrice);
  if (input === null) return;

  const newPrice = Number(input);
  if (isNaN(newPrice) || newPrice <= 0) {
    alert("Please enter a valid price greater than 0.");
    return;
  }

  const response = await fetch(API_BASE + "/vehicles/" + id + "/price", {
    method: "PATCH",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ price: newPrice })
  });

  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert("Price updated!");
  await loadVehicles();
}

// Sell an Available vehicle to the customer chosen in that row's dropdown.
async function sellVehicle(id) {
  const select = document.getElementById("sellCust_" + id);
  const customerId = select ? Number(select.value) : 0;

  if (!customerId) {
    alert("Please select a buyer from the dropdown next to Sell.");
    return;
  }

  if (!confirm("Sell vehicle #" + id + " to the selected customer?")) {
    return;
  }

  const response = await fetch(API_BASE + "/vehicles/" + id + "/sell", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ customerId: customerId })
  });

  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert("Vehicle sold successfully!");
  await loadVehicles();
}

// Load soft-deleted vehicles and render them in the Deleted Vehicles table.
async function loadDeletedVehicles() {
  const response = await fetch(API_BASE + "/vehicles/deleted");
  if (!response.ok) {
    showError(await getApiError(response));
    return;
  }

  const deletedList = await response.json();
  const tbody = document.getElementById("deletedBody");
  tbody.innerHTML = "";

  if (deletedList.length === 0) {
    tbody.innerHTML = '<tr><td colspan="9">No deleted vehicles.</td></tr>';
    return;
  }

  for (const v of deletedList) {
    const tr = document.createElement("tr");
    tr.innerHTML =
      "<td>" + v.vehicleId + "</td>" +
      "<td>" + escapeHtml(v.vin) + "</td>" +
      "<td>" + escapeHtml(v.dealerName) + "</td>" +
      "<td>" + escapeHtml(v.make) + "</td>" +
      "<td>" + escapeHtml(v.model) + "</td>" +
      "<td>" + v.year + "</td>" +
      "<td>$" + Number(v.price).toFixed(2) + "</td>" +
      "<td>" + escapeHtml(v.deletedAt ? v.deletedAt.slice(0, 19).replace("T", " ") : "") + "</td>" +
      '<td><button type="button" onclick="recoverVehicle(' + v.vehicleId + ')">Recover</button></td>';
    tbody.appendChild(tr);
  }
}

// Recover a soft-deleted vehicle and refresh both tables.
async function recoverVehicle(id) {
  const response = await fetch(API_BASE + "/vehicles/" + id + "/recover", { method: "POST" });
  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert("Vehicle recovered!");
  await loadVehicles();
  await loadDeletedVehicles();
}

// Wire up button and form event listeners when the page finishes loading.
document.addEventListener("DOMContentLoaded", async () => {
  document.getElementById("vehicleForm").addEventListener("submit", saveVehicle);
  document.getElementById("cancelBtn").addEventListener("click", clearForm);

  document.getElementById("searchBtn").addEventListener("click", () => {
    currentPage = 1;
    loadVehicles();
  });

  document.getElementById("resetBtn").addEventListener("click", () => {
    document.getElementById("searchInput").value = "";
    currentPage = 1;
    loadVehicles();
  });

  document.getElementById("prevBtn").addEventListener("click", () => {
    if (currentPage > 1) {
      currentPage--;
      loadVehicles();
    }
  });

  document.getElementById("nextBtn").addEventListener("click", () => {
    if (currentPage < totalPages) {
      currentPage++;
      loadVehicles();
    }
  });

  document.getElementById("showDeletedBtn").addEventListener("click", async () => {
    showingDeleted = !showingDeleted;
    document.getElementById("deletedSection").hidden = !showingDeleted;
    document.getElementById("showDeletedBtn").textContent = showingDeleted ? "Hide Deleted" : "Show Deleted";
    if (showingDeleted) {
      await loadDeletedVehicles();
    }
  });

  await loadDropdowns();
  await loadVehicles();
});
