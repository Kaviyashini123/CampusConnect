

import ballerina/test;
import ballerina/http;

// Helper: Validate standardized API error responses.
function assertErrorResponse(
    http:Response response,
    int expectedStatus,
    string expectedError,
    string expectedMessage
) returns error? {

    test:assertEquals(response.statusCode, expectedStatus);

    json|error payload = response.getJsonPayload();
    if payload is error {
        return payload;
    }

    map<json> errorPayload = check payload.ensureType();

    json actualError = check errorPayload.get("error");
    json actualMessage = check errorPayload.get("message");
    json actualStatus = check errorPayload.get("status");

    test:assertEquals(actualError, expectedError);
    test:assertEquals(actualMessage, expectedMessage);
    test:assertEquals(actualStatus, expectedStatus);
}

// 1. Test database connection
@test:Config {}
function testDatabaseConnection() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    http:Response response = check apiClient->get("/opportunities/db_check");

    test:assertEquals(response.statusCode, 200);

    json|error payload = response.getJsonPayload();
    if payload is error {
        return payload;
    }

    test:assertEquals(payload.connected, true);
}

// 2. Test GET all opportunities
@test:Config {}
function testGetAllOpportunities() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    http:Response response = check apiClient->get("/opportunities");

    test:assertEquals(response.statusCode, 200);

    json|error payload = response.getJsonPayload();
    if payload is error {
        return payload;
    }

    test:assertTrue(payload is json[]);
}

// 3. Test GET opportunity by ID
@test:Config {}
function testGetOpportunityById() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json newOpportunity = {
        title: "GET Test Opportunity",
        company: "CampusConnect Test",
        category: "Internship",
        location: "Colombo"
    };

    http:Response createResponse = check apiClient->post(
        "/opportunities",
        newOpportunity
    );

    test:assertEquals(createResponse.statusCode, 201);

    json|error createPayload = createResponse.getJsonPayload();
    if createPayload is error {
        return createPayload;
    }

    int createdId = check createPayload.opportunity.id.ensureType();

    http:Response getResponse = check apiClient->get(
        string `/opportunities/${createdId}`
    );

    test:assertEquals(getResponse.statusCode, 200);

    json|error getPayload = getResponse.getJsonPayload();
    if getPayload is error {
        return getPayload;
    }

    test:assertEquals(getPayload.id, createdId);
    test:assertEquals(getPayload.title, "GET Test Opportunity");

    http:Response deleteResponse = check apiClient->delete(
        string `/opportunities/${createdId}`
    );

    test:assertEquals(deleteResponse.statusCode, 200);
}

// 4. Test POST - Create opportunity
@test:Config {}
function testCreateOpportunity() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json newOpportunity = {
        title: "Automated Test Intern",
        company: "CampusConnect Test Company",
        category: "Internship",
        location: "Colombo"
    };

    http:Response response = check apiClient->post(
        "/opportunities",
        newOpportunity
    );

    test:assertEquals(response.statusCode, 201);

    json|error payload = response.getJsonPayload();
    if payload is error {
        return payload;
    }

    test:assertEquals(payload.message, "Opportunity added successfully!");
    test:assertEquals(payload.opportunity.title, "Automated Test Intern");

    int createdId = check payload.opportunity.id.ensureType();

    http:Response deleteResponse = check apiClient->delete(
        string `/opportunities/${createdId}`
    );

    test:assertEquals(deleteResponse.statusCode, 200);
}

// 5. Test POST validation - Empty title
@test:Config {}
function testCreateOpportunityWithEmptyTitle() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json invalidOpportunity = {
        title: "",
        company: "Test Company",
        category: "Internship",
        location: "Colombo"
    };

    http:Response response = check apiClient->post(
        "/opportunities",
        invalidOpportunity
    );

    check assertErrorResponse(
        response,
        400,
        "Bad Request",
        "All opportunity fields are required."
    );
}

// 6. Test PUT - Update opportunity
@test:Config {}
function testUpdateOpportunity() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json newOpportunity = {
        title: "Original Test Opportunity",
        company: "CampusConnect Test",
        category: "Internship",
        location: "Colombo"
    };

    http:Response createResponse = check apiClient->post(
        "/opportunities",
        newOpportunity
    );

    test:assertEquals(createResponse.statusCode, 201);

    json|error createPayload = createResponse.getJsonPayload();
    if createPayload is error {
        return createPayload;
    }

    int createdId = check createPayload.opportunity.id.ensureType();

    json updatedOpportunity = {
        title: "Updated Test Opportunity",
        company: "CampusConnect Test",
        category: "Internship",
        location: "Dehiwala"
    };

    http:Response updateResponse = check apiClient->put(
        string `/opportunities/${createdId}`,
        updatedOpportunity
    );

    test:assertEquals(updateResponse.statusCode, 200);

    json|error updatePayload = updateResponse.getJsonPayload();
    if updatePayload is error {
        return updatePayload;
    }

    test:assertEquals(
        updatePayload.message,
        "Opportunity updated successfully!"
    );
    test:assertEquals(updatePayload.id, createdId);

    http:Response deleteResponse = check apiClient->delete(
        string `/opportunities/${createdId}`
    );

    test:assertEquals(deleteResponse.statusCode, 200);
}

// 7. Test DELETE - Create and delete temporary opportunity
@test:Config {}
function testDeleteOpportunity() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json newOpportunity = {
        title: "Temporary Delete Test",
        company: "CampusConnect Test",
        category: "Internship",
        location: "Colombo"
    };

    http:Response createResponse = check apiClient->post(
        "/opportunities",
        newOpportunity
    );

    test:assertEquals(createResponse.statusCode, 201);

    json|error createPayload = createResponse.getJsonPayload();
    if createPayload is error {
        return createPayload;
    }

    int createdId = check createPayload.opportunity.id.ensureType();

    http:Response deleteResponse = check apiClient->delete(
        string `/opportunities/${createdId}`
    );

    test:assertEquals(deleteResponse.statusCode, 200);

    http:Response getResponse = check apiClient->get(
        string `/opportunities/${createdId}`
    );

    test:assertEquals(getResponse.statusCode, 404);
}

// 8. Test POST validation - Empty company
@test:Config {}
function testCreateOpportunityWithEmptyCompany() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json invalidOpportunity = {
        title: "Test Intern",
        company: "",
        category: "Internship",
        location: "Colombo"
    };

    http:Response response = check apiClient->post(
        "/opportunities",
        invalidOpportunity
    );

    test:assertEquals(response.statusCode, 400);
}

// 9. Test POST validation - Empty category
@test:Config {}
function testCreateOpportunityWithEmptyCategory() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json invalidOpportunity = {
        title: "Test Intern",
        company: "Test Company",
        category: "",
        location: "Colombo"
    };

    http:Response response = check apiClient->post(
        "/opportunities",
        invalidOpportunity
    );

    test:assertEquals(response.statusCode, 400);
}

// 10. Test POST validation - Empty location
@test:Config {}
function testCreateOpportunityWithEmptyLocation() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json invalidOpportunity = {
        title: "Test Intern",
        company: "Test Company",
        category: "Internship",
        location: ""
    };

    http:Response response = check apiClient->post(
        "/opportunities",
        invalidOpportunity
    );

    test:assertEquals(response.statusCode, 400);
}

// 11. Test PUT validation - Empty title
@test:Config {}
function testUpdateOpportunityWithEmptyTitle() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json newOpportunity = {
        title: "Original Test Opportunity",
        company: "CampusConnect Test",
        category: "Internship",
        location: "Colombo"
    };

    http:Response createResponse = check apiClient->post(
        "/opportunities",
        newOpportunity
    );

    test:assertEquals(createResponse.statusCode, 201);

    json|error createPayload = createResponse.getJsonPayload();
    if createPayload is error {
        return createPayload;
    }

    int createdId = check createPayload.opportunity.id.ensureType();

    json invalidOpportunity = {
        title: "",
        company: "CampusConnect Test",
        category: "Internship",
        location: "Colombo"
    };

    http:Response updateResponse = check apiClient->put(
        string `/opportunities/${createdId}`,
        invalidOpportunity
    );

    check assertErrorResponse(
        updateResponse,
        400,
        "Bad Request",
        "All opportunity fields are required."
    );

    http:Response deleteResponse = check apiClient->delete(
        string `/opportunities/${createdId}`
    );

    test:assertEquals(deleteResponse.statusCode, 200);
}

// 12. Test GET - Nonexistent opportunity (404)
@test:Config {}
function testGetNonexistentOpportunity() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    http:Response response = check apiClient->get("/opportunities/999999");

    check assertErrorResponse(
        response,
        404,
        "Not Found",
        "Opportunity not found."
    );
}

// 13. Test DELETE - Nonexistent opportunity (404)
@test:Config {}
function testDeleteNonexistentOpportunity() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    http:Response response = check apiClient->delete("/opportunities/999999");

    check assertErrorResponse(
        response,
        404,
        "Not Found",
        "Opportunity not found."
    );
}

// 14. Test GET - Zero ID validation
@test:Config {}
function testGetOpportunityWithZeroId() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    http:Response response = check apiClient->get("/opportunities/0");

    check assertErrorResponse(
        response,
        400,
        "Bad Request",
        "Opportunity ID must be greater than zero."
    );
}

// 15. Test PUT - Zero ID validation
@test:Config {}
function testUpdateOpportunityWithZeroId() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    json updatedOpportunity = {
        title: "Updated Test Opportunity",
        company: "CampusConnect Test",
        category: "Internship",
        location: "Colombo"
    };

    http:Response response = check apiClient->put(
        "/opportunities/0",
        updatedOpportunity
    );

    check assertErrorResponse(
        response,
        400,
        "Bad Request",
        "Opportunity ID must be greater than zero."
    );
}

// 16. Test DELETE - Zero ID validation
@test:Config {}
function testDeleteOpportunityWithZeroId() returns error? {
    http:Client apiClient = check new ("http://localhost:8080");

    http:Response response = check apiClient->delete("/opportunities/0");

    check assertErrorResponse(
        response,
        400,
        "Bad Request",
        "Opportunity ID must be greater than zero."
    );
}
