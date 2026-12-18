// Simple JavaScript for running read-only SELECT queries via POST /api/query.
const API_BASE = "/api";

const EXAMPLE_QUERIES = {
  allVehicles: "SELECT * FROM dbo.vw_VehicleDetails;",
  byDealer:
    "SELECT d.DealerName, d.City, v.Make, v.Model, v.Year, v.Price, v.Status\n" +
    "FROM dbo.Vehicles v\n" +
    "INNER JOIN dbo.Dealers d ON v.DealerId = d.DealerId\n" +
    "WHERE v.IsDeleted = 0 AND d.IsDeleted = 0\n" +
    "ORDER BY d.DealerName, v.Make;",
  underPrice:
    "SELECT VehicleId, Make, Model, Year, Color, FuelType, Price\n" +
    "FROM dbo.Vehicles\n" +
    "WHERE IsDeleted = 0 AND Status = 'Available' AND Price < 35000\n" +
    "ORDER BY Price ASC;",
  countPerDealer:
    "SELECT d.DealerName,\n" +
    "       COUNT(v.VehicleId) AS TotalVehicles,\n" +
    "       SUM(CASE WHEN v.Status = 'Available' THEN 1 ELSE 0 END) AS AvailableVehicles,\n" +
    "       SUM(CASE WHEN v.Status = 'Sold' THEN 1 ELSE 0 END) AS SoldVehicles\n" +
    "FROM dbo.Dealers d\n" +
    "LEFT JOIN dbo.Vehicles v ON d.DealerId = v.DealerId AND v.IsDeleted = 0\n" +
    "WHERE d.IsDeleted = 0\n" +
    "GROUP BY d.DealerName\n" +
    "ORDER BY TotalVehicles DESC;",
  customersBought:
    "SELECT c.FullName AS CustomerName, c.Phone, v.Make, v.Model, v.Year, v.Price, d.DealerName\n" +
    "FROM dbo.Customers c\n" +
    "INNER JOIN dbo.Vehicles v ON c.CustomerId = v.CustomerId\n" +
    "INNER JOIN dbo.Dealers d ON v.DealerId = d.DealerId\n" +
    "WHERE c.IsDeleted = 0 AND v.IsDeleted = 0 AND v.Status = 'Sold'\n" +
    "ORDER BY c.FullName;"
};

// Safely escape all values before inserting into HTML to prevent XSS.
function escapeHtml(text) {
  if (text === null || text === undefined) return "";
  return String(text)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

// Show or clear error messages in red above the form.
function showError(msg) {
  document.getElementById("errorMsg").textContent = msg || "";
}

// Clear previous query results, truncation notice, and stats.
function clearResults() {
  document.getElementById("resultsHead").innerHTML = "";
  document.getElementById("resultsBody").innerHTML = "";
  document.getElementById("truncatedMsg").hidden = true;
  document.getElementById("queryStats").textContent = "";
}

// Read JSON error message returned by the API.
async function getApiError(response) {
  try {
    const data = await response.json();
    return data.error || data.title || "Query failed.";
  } catch {
    return "Query failed (HTTP " + response.status + ").";
  }
}

// Build table headers and rows dynamically from whatever columns the SQL query returned.
function renderResults(data) {
  const thead = document.getElementById("resultsHead");
  const tbody = document.getElementById("resultsBody");
  const truncatedMsg = document.getElementById("truncatedMsg");
  const stats = document.getElementById("queryStats");

  thead.innerHTML = "";
  tbody.innerHTML = "";

  const columns = data.columns || [];
  const rows = data.rows || [];

  if (columns.length > 0) {
    let headerHtml = "<tr>";
    for (const col of columns) {
      headerHtml += "<th>" + escapeHtml(col) + "</th>";
    }
    headerHtml += "</tr>";
    thead.innerHTML = headerHtml;
  }

  if (rows.length === 0) {
    const colSpan = Math.max(columns.length, 1);
    tbody.innerHTML = '<tr><td colspan="' + colSpan + '">Query returned 0 rows.</td></tr>';
  } else {
    let bodyHtml = "";
    for (const row of rows) {
      bodyHtml += "<tr>";
      for (const cell of row) {
        if (cell === null || cell === undefined) {
          bodyHtml += "<td>NULL</td>";
        } else {
          bodyHtml += "<td>" + escapeHtml(cell) + "</td>";
        }
      }
      bodyHtml += "</tr>";
    }
    tbody.innerHTML = bodyHtml;
  }

  truncatedMsg.hidden = !data.truncated;
  stats.textContent = "Rows returned: " + data.rowCount + " | Execution time: " + data.elapsedMs + " ms";
}

// Send the SQL query to POST /api/query and display results or errors.
async function runQuery(event) {
  event.preventDefault();
  showError("");
  clearResults();

  const sql = document.getElementById("sqlInput").value.trim();
  if (!sql) {
    alert("Please enter a SELECT SQL query.");
    return;
  }

  const response = await fetch(API_BASE + "/query", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ sql: sql })
  });

  if (!response.ok) {
    const err = await getApiError(response);
    showError(err);
    return;
  }

  const data = await response.json();
  renderResults(data);
}

// Fill the textarea with one of the example queries.
function fillExample(key) {
  showError("");
  document.getElementById("sqlInput").value = EXAMPLE_QUERIES[key];
}

// Wire up buttons and form submit handler on page load.
document.addEventListener("DOMContentLoaded", () => {
  document.getElementById("queryForm").addEventListener("submit", runQuery);

  document.getElementById("clearBtn").addEventListener("click", () => {
    document.getElementById("sqlInput").value = "";
    showError("");
    clearResults();
  });

  document.getElementById("exAllVehiclesBtn").addEventListener("click", () => fillExample("allVehicles"));
  document.getElementById("exByDealerBtn").addEventListener("click", () => fillExample("byDealer"));
  document.getElementById("exUnderPriceBtn").addEventListener("click", () => fillExample("underPrice"));
  document.getElementById("exCountDealerBtn").addEventListener("click", () => fillExample("countPerDealer"));
  document.getElementById("exCustomerBoughtBtn").addEventListener("click", () => fillExample("customersBought"));

  // Pre-fill the first example so the page is immediately ready to test.
  fillExample("allVehicles");
});
