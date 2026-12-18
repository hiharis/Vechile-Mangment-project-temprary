// Simple JavaScript for managing Customers via the ASP.NET Core API.
const API_BASE = "/api";

let currentPage = 1;
const pageSize = 10;
let totalPages = 1;
let showingDeleted = false;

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

// Load active customers for the current search text and page.
async function loadCustomers() {
  showError("");
  const search = document.getElementById("searchInput").value.trim();
  const url = API_BASE + "/customers?search=" + encodeURIComponent(search) +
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

  const tbody = document.getElementById("customersBody");
  tbody.innerHTML = "";

  if (!data.items || data.items.length === 0) {
    tbody.innerHTML = '<tr><td colspan="7">No customers found.</td></tr>';
  } else {
    for (const c of data.items) {
      const tr = document.createElement("tr");
      tr.innerHTML =
        "<td>" + c.customerId + "</td>" +
        "<td>" + escapeHtml(c.fullName) + "</td>" +
        "<td>" + escapeHtml(c.phone) + "</td>" +
        "<td>" + escapeHtml(c.email) + "</td>" +
        "<td>" + escapeHtml(c.address) + "</td>" +
        "<td>" + escapeHtml(c.createdAt ? c.createdAt.slice(0, 19).replace("T", " ") : "") + "</td>" +
        "<td>" +
          '<button type="button" onclick="editCustomer(' + c.customerId + ')">Edit</button> ' +
          '<button type="button" onclick="deleteCustomer(' + c.customerId + ')">Delete</button>' +
        "</td>";
      tbody.appendChild(tr);
    }
  }

  document.getElementById("pageInfo").textContent =
    "Page " + currentPage + " of " + totalPages + " (Total: " + data.totalCount + ")";
  document.getElementById("prevBtn").disabled = currentPage <= 1;
  document.getElementById("nextBtn").disabled = currentPage >= totalPages;
}

// Save (Add or Update) a customer when the form is submitted.
async function saveCustomer(event) {
  event.preventDefault();
  showError("");

  const id = document.getElementById("customerId").value;
  const payload = {
    fullName: document.getElementById("fullName").value.trim(),
    phone: document.getElementById("phone").value.trim(),
    email: document.getElementById("email").value.trim(),
    address: document.getElementById("address").value.trim()
  };

  const url = id ? API_BASE + "/customers/" + id : API_BASE + "/customers";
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

  alert(id ? "Customer updated!" : "Customer added!");
  clearForm();
  await loadCustomers();
}

// Load a customer into the Add/Edit form.
async function editCustomer(id) {
  showError("");
  const response = await fetch(API_BASE + "/customers/" + id);
  if (!response.ok) {
    showError(await getApiError(response));
    return;
  }

  const c = await response.json();
  document.getElementById("formTitle").textContent = "Edit Customer #" + c.customerId;
  document.getElementById("customerId").value = c.customerId;
  document.getElementById("fullName").value = c.fullName;
  document.getElementById("phone").value = c.phone;
  document.getElementById("email").value = c.email;
  document.getElementById("address").value = c.address;
  window.scrollTo(0, 0);
}

// Reset the Add/Edit form.
function clearForm() {
  document.getElementById("formTitle").textContent = "Add Customer";
  document.getElementById("customerForm").reset();
  document.getElementById("customerId").value = "";
}

// Soft delete a customer after user confirmation.
async function deleteCustomer(id) {
  if (!confirm("Are you sure you want to delete customer #" + id + "?")) {
    return;
  }

  const response = await fetch(API_BASE + "/customers/" + id, { method: "DELETE" });
  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert("Customer deleted.");
  await loadCustomers();
  if (showingDeleted) await loadDeletedCustomers();
}

// Load soft-deleted customers and render them in the Deleted Customers table.
async function loadDeletedCustomers() {
  const response = await fetch(API_BASE + "/customers/deleted");
  if (!response.ok) {
    showError(await getApiError(response));
    return;
  }

  const deletedList = await response.json();
  const tbody = document.getElementById("deletedBody");
  tbody.innerHTML = "";

  if (deletedList.length === 0) {
    tbody.innerHTML = '<tr><td colspan="7">No deleted customers.</td></tr>';
    return;
  }

  for (const c of deletedList) {
    const tr = document.createElement("tr");
    tr.innerHTML =
      "<td>" + c.customerId + "</td>" +
      "<td>" + escapeHtml(c.fullName) + "</td>" +
      "<td>" + escapeHtml(c.phone) + "</td>" +
      "<td>" + escapeHtml(c.email) + "</td>" +
      "<td>" + escapeHtml(c.address) + "</td>" +
      "<td>" + escapeHtml(c.deletedAt ? c.deletedAt.slice(0, 19).replace("T", " ") : "") + "</td>" +
      '<td><button type="button" onclick="recoverCustomer(' + c.customerId + ')">Recover</button></td>';
    tbody.appendChild(tr);
  }
}

// Recover a soft-deleted customer and refresh both tables.
async function recoverCustomer(id) {
  const response = await fetch(API_BASE + "/customers/" + id + "/recover", { method: "POST" });
  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert("Customer recovered!");
  await loadCustomers();
  await loadDeletedCustomers();
}

// Wire up button and form event listeners when the page loads.
document.addEventListener("DOMContentLoaded", () => {
  document.getElementById("customerForm").addEventListener("submit", saveCustomer);
  document.getElementById("cancelBtn").addEventListener("click", clearForm);

  document.getElementById("searchBtn").addEventListener("click", () => {
    currentPage = 1;
    loadCustomers();
  });

  document.getElementById("resetBtn").addEventListener("click", () => {
    document.getElementById("searchInput").value = "";
    currentPage = 1;
    loadCustomers();
  });

  document.getElementById("prevBtn").addEventListener("click", () => {
    if (currentPage > 1) {
      currentPage--;
      loadCustomers();
    }
  });

  document.getElementById("nextBtn").addEventListener("click", () => {
    if (currentPage < totalPages) {
      currentPage++;
      loadCustomers();
    }
  });

  document.getElementById("showDeletedBtn").addEventListener("click", async () => {
    showingDeleted = !showingDeleted;
    document.getElementById("deletedSection").hidden = !showingDeleted;
    document.getElementById("showDeletedBtn").textContent = showingDeleted ? "Hide Deleted" : "Show Deleted";
    if (showingDeleted) {
      await loadDeletedCustomers();
    }
  });

  loadCustomers();
});
