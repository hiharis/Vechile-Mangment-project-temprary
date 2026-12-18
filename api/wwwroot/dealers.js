// Simple JavaScript for managing Dealers via the ASP.NET Core API.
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

// Load active dealers for the current search text and page.
async function loadDealers() {
  showError("");
  const search = document.getElementById("searchInput").value.trim();
  const url = API_BASE + "/dealers?search=" + encodeURIComponent(search) +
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

  const tbody = document.getElementById("dealersBody");
  tbody.innerHTML = "";

  if (!data.items || data.items.length === 0) {
    tbody.innerHTML = '<tr><td colspan="7">No dealers found.</td></tr>';
  } else {
    for (const d of data.items) {
      const tr = document.createElement("tr");
      tr.innerHTML =
        "<td>" + d.dealerId + "</td>" +
        "<td>" + escapeHtml(d.dealerName) + "</td>" +
        "<td>" + escapeHtml(d.city) + "</td>" +
        "<td>" + escapeHtml(d.phone) + "</td>" +
        "<td>" + escapeHtml(d.email) + "</td>" +
        "<td>" + escapeHtml(d.createdAt ? d.createdAt.slice(0, 19).replace("T", " ") : "") + "</td>" +
        "<td>" +
          '<button type="button" onclick="editDealer(' + d.dealerId + ')">Edit</button> ' +
          '<button type="button" onclick="deleteDealer(' + d.dealerId + ')">Delete</button>' +
        "</td>";
      tbody.appendChild(tr);
    }
  }

  document.getElementById("pageInfo").textContent =
    "Page " + currentPage + " of " + totalPages + " (Total: " + data.totalCount + ")";
  document.getElementById("prevBtn").disabled = currentPage <= 1;
  document.getElementById("nextBtn").disabled = currentPage >= totalPages;
}

// Save (Add or Update) a dealer when the form is submitted.
async function saveDealer(event) {
  event.preventDefault();
  showError("");

  const id = document.getElementById("dealerId").value;
  const payload = {
    dealerName: document.getElementById("dealerName").value.trim(),
    city: document.getElementById("city").value.trim(),
    phone: document.getElementById("phone").value.trim(),
    email: document.getElementById("email").value.trim()
  };

  const url = id ? API_BASE + "/dealers/" + id : API_BASE + "/dealers";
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

  alert(id ? "Dealer updated!" : "Dealer added!");
  clearForm();
  await loadDealers();
}

// Load a dealer into the Add/Edit form.
async function editDealer(id) {
  showError("");
  const response = await fetch(API_BASE + "/dealers/" + id);
  if (!response.ok) {
    showError(await getApiError(response));
    return;
  }

  const d = await response.json();
  document.getElementById("formTitle").textContent = "Edit Dealer #" + d.dealerId;
  document.getElementById("dealerId").value = d.dealerId;
  document.getElementById("dealerName").value = d.dealerName;
  document.getElementById("city").value = d.city;
  document.getElementById("phone").value = d.phone;
  document.getElementById("email").value = d.email;
  window.scrollTo(0, 0);
}

// Reset the Add/Edit form.
function clearForm() {
  document.getElementById("formTitle").textContent = "Add Dealer";
  document.getElementById("dealerForm").reset();
  document.getElementById("dealerId").value = "";
}

// Soft delete a dealer after user confirmation.
// If the dealer still has active vehicles, the stored procedure returns an error message.
async function deleteDealer(id) {
  if (!confirm("Are you sure you want to delete dealer #" + id + "?")) {
    return;
  }

  const response = await fetch(API_BASE + "/dealers/" + id, { method: "DELETE" });
  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert("Dealer deleted.");
  await loadDealers();
  if (showingDeleted) await loadDeletedDealers();
}

// Load soft-deleted dealers and render them in the Deleted Dealers table.
async function loadDeletedDealers() {
  const response = await fetch(API_BASE + "/dealers/deleted");
  if (!response.ok) {
    showError(await getApiError(response));
    return;
  }

  const deletedList = await response.json();
  const tbody = document.getElementById("deletedBody");
  tbody.innerHTML = "";

  if (deletedList.length === 0) {
    tbody.innerHTML = '<tr><td colspan="7">No deleted dealers.</td></tr>';
    return;
  }

  for (const d of deletedList) {
    const tr = document.createElement("tr");
    tr.innerHTML =
      "<td>" + d.dealerId + "</td>" +
      "<td>" + escapeHtml(d.dealerName) + "</td>" +
      "<td>" + escapeHtml(d.city) + "</td>" +
      "<td>" + escapeHtml(d.phone) + "</td>" +
      "<td>" + escapeHtml(d.email) + "</td>" +
      "<td>" + escapeHtml(d.deletedAt ? d.deletedAt.slice(0, 19).replace("T", " ") : "") + "</td>" +
      '<td><button type="button" onclick="recoverDealer(' + d.dealerId + ')">Recover</button></td>';
    tbody.appendChild(tr);
  }
}

// Recover a soft-deleted dealer and refresh both tables.
async function recoverDealer(id) {
  const response = await fetch(API_BASE + "/dealers/" + id + "/recover", { method: "POST" });
  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    alert(err);
    return;
  }

  alert("Dealer recovered!");
  await loadDealers();
  await loadDeletedDealers();
}

// Wire up button and form event listeners when the page loads.
document.addEventListener("DOMContentLoaded", () => {
  document.getElementById("dealerForm").addEventListener("submit", saveDealer);
  document.getElementById("cancelBtn").addEventListener("click", clearForm);

  document.getElementById("searchBtn").addEventListener("click", () => {
    currentPage = 1;
    loadDealers();
  });

  document.getElementById("resetBtn").addEventListener("click", () => {
    document.getElementById("searchInput").value = "";
    currentPage = 1;
    loadDealers();
  });

  document.getElementById("prevBtn").addEventListener("click", () => {
    if (currentPage > 1) {
      currentPage--;
      loadDealers();
    }
  });

  document.getElementById("nextBtn").addEventListener("click", () => {
    if (currentPage < totalPages) {
      currentPage++;
      loadDealers();
    }
  });

  document.getElementById("showDeletedBtn").addEventListener("click", async () => {
    showingDeleted = !showingDeleted;
    document.getElementById("deletedSection").hidden = !showingDeleted;
    document.getElementById("showDeletedBtn").textContent = showingDeleted ? "Hide Deleted" : "Show Deleted";
    if (showingDeleted) {
      await loadDeletedDealers();
    }
  });

  loadDealers();
});
