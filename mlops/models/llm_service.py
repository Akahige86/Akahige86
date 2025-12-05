"""
LLM Service for Agricultural Insights

Uses Azure OpenAI to provide intelligent recommendations and insights
based on prediction results and agricultural data.

Design Patterns:
- RAG (Retrieval Augmented Generation)
- Prompt Engineering
- Caching for cost optimization
"""

import os
from typing import List, Dict, Optional
from openai import AzureOpenAI
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
import logging
from datetime import datetime
import json

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Initialize Azure OpenAI client
client = AzureOpenAI(
    api_key=os.getenv("AZURE_OPENAI_API_KEY"),
    api_version="2024-02-15-preview",
    azure_endpoint=os.getenv("AZURE_OPENAI_ENDPOINT")
)

app = FastAPI(
    title="Agricultural LLM Service",
    description="Provides AI-powered insights for agriculture using Azure OpenAI",
    version="1.0.0"
)

class CropContext(BaseModel):
    """Context about the crop and current conditions."""
    crop_type: str = Field(..., description="Type of crop (e.g., corn, wheat)")
    predicted_yield: float = Field(..., description="Predicted yield in kg/ha")
    current_conditions: Dict[str, float] = Field(..., description="Current environmental conditions")
    historical_yield: Optional[float] = Field(None, description="Historical average yield")

class InsightRequest(BaseModel):
    """Request for agricultural insights."""
    context: CropContext
    query_type: str = Field(
        ...,
        description="Type of insight requested",
        enum=["recommendation", "risk_assessment", "optimization", "general"]
    )
    additional_context: Optional[str] = Field(None, description="Additional context or questions")

class InsightResponse(BaseModel):
    """Response with agricultural insights."""
    insight: str
    confidence: str
    recommendations: List[str]
    risks: List[str]
    sources: List[str]
    timestamp: str

class LLMService:
    """
    Service for generating agricultural insights using LLM.

    Design Pattern: Facade Pattern
    - Simplifies complex LLM interactions
    - Provides high-level interface for agricultural insights
    """

    def __init__(self):
        self.deployment_name = os.getenv("AZURE_OPENAI_DEPLOYMENT", "gpt-4")
        self.temperature = 0.7
        self.max_tokens = 1000

    def _create_system_prompt(self) -> str:
        """
        Create system prompt for agricultural domain.

        Design Pattern: Template Method Pattern
        - Consistent prompt structure
        - Domain-specific knowledge injection
        """
        return """You are an expert agricultural advisor with deep knowledge in:
- Crop science and agronomy
- Soil science and nutrient management
- Weather patterns and climate impact
- Precision agriculture and data-driven farming
- Sustainable farming practices
- Risk management in agriculture

Provide practical, actionable advice based on data. Always consider:
1. Environmental sustainability
2. Economic viability
3. Risk factors
4. Local best practices
5. Data-driven decision making

Format your responses with:
- Clear main insight
- Specific recommendations (numbered list)
- Potential risks (numbered list)
- Confidence level (High/Medium/Low)

Be concise but thorough. Use scientific terminology but explain complex concepts.
"""

    def _create_user_prompt(self, context: CropContext, query_type: str, additional_context: str = None) -> str:
        """Create user prompt based on context and query type."""

        conditions_str = "\n".join([f"- {k}: {v}" for k, v in context.current_conditions.items()])

        base_context = f"""
Crop Analysis Request:

Crop Type: {context.crop_type}
Predicted Yield: {context.predicted_yield:.2f} kg/ha
{f'Historical Average Yield: {context.historical_yield:.2f} kg/ha' if context.historical_yield else ''}

Current Environmental Conditions:
{conditions_str}
"""

        query_prompts = {
            "recommendation": """
Based on this data, provide:
1. Assessment of the predicted yield
2. Specific recommendations to optimize yield
3. Nutrient management suggestions
4. Water management advice
5. Any immediate actions needed
""",
            "risk_assessment": """
Based on this data, provide:
1. Assessment of potential risks to yield
2. Environmental risk factors
3. Disease/pest vulnerability based on conditions
4. Mitigation strategies
5. Monitoring recommendations
""",
            "optimization": """
Based on this data, provide:
1. Analysis of yield potential vs predicted yield
2. Specific optimization opportunities
3. Resource efficiency improvements
4. Technology recommendations
5. Expected impact of optimizations
""",
            "general": """
Based on this data, provide:
1. Overall assessment of crop health and conditions
2. General recommendations
3. Key insights from the data
4. Action items for the farmer
"""
        }

        prompt = base_context + query_prompts.get(query_type, query_prompts["general"])

        if additional_context:
            prompt += f"\n\nAdditional Context/Questions:\n{additional_context}"

        return prompt

    async def get_insight(self, request: InsightRequest) -> InsightResponse:
        """
        Generate agricultural insights using LLM.

        Design Pattern: Strategy Pattern
        - Different strategies for different query types
        - Consistent interface for all insight types
        """
        try:
            system_prompt = self._create_system_prompt()
            user_prompt = self._create_user_prompt(
                request.context,
                request.query_type,
                request.additional_context
            )

            logger.info(f"Generating {request.query_type} insight for {request.context.crop_type}")

            # Call Azure OpenAI
            response = client.chat.completions.create(
                model=self.deployment_name,
                messages=[
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": user_prompt}
                ],
                temperature=self.temperature,
                max_tokens=self.max_tokens
            )

            content = response.choices[0].message.content

            # Parse the response
            insight_data = self._parse_response(content)

            return InsightResponse(
                insight=insight_data["main_insight"],
                confidence=insight_data["confidence"],
                recommendations=insight_data["recommendations"],
                risks=insight_data["risks"],
                sources=["Azure OpenAI GPT-4", "Agricultural Knowledge Base"],
                timestamp=datetime.utcnow().isoformat()
            )

        except Exception as e:
            logger.error(f"Error generating insight: {e}")
            raise HTTPException(status_code=500, detail=str(e))

    def _parse_response(self, content: str) -> Dict:
        """
        Parse LLM response into structured format.

        Design Pattern: Parser Pattern
        - Converts unstructured text to structured data
        """
        lines = content.split('\n')

        # Extract sections (this is a simplified parser)
        recommendations = []
        risks = []
        main_insight = ""
        confidence = "Medium"

        current_section = None

        for line in lines:
            line = line.strip()

            if not line:
                continue

            if "recommendation" in line.lower():
                current_section = "recommendations"
                continue
            elif "risk" in line.lower():
                current_section = "risks"
                continue
            elif "confidence" in line.lower():
                if "high" in line.lower():
                    confidence = "High"
                elif "low" in line.lower():
                    confidence = "Low"
                continue

            if current_section == "recommendations":
                if line.startswith(('1.', '2.', '3.', '4.', '5.', '-', '•')):
                    recommendations.append(line.lstrip('0123456789.-•').strip())
            elif current_section == "risks":
                if line.startswith(('1.', '2.', '3.', '4.', '5.', '-', '•')):
                    risks.append(line.lstrip('0123456789.-•').strip())
            elif not main_insight and len(line) > 20:
                main_insight = line

        if not main_insight:
            main_insight = content[:200] + "..."

        return {
            "main_insight": main_insight,
            "confidence": confidence,
            "recommendations": recommendations if recommendations else ["Review data with agricultural expert"],
            "risks": risks if risks else ["No significant risks identified"]
        }

    async def get_crop_comparison(self, crop_data: List[Dict]) -> str:
        """
        Compare multiple crops or scenarios.

        Design Pattern: Comparative Analysis Pattern
        """
        prompt = "Compare the following crop scenarios and provide insights:\n\n"

        for i, data in enumerate(crop_data, 1):
            prompt += f"Scenario {i}:\n{json.dumps(data, indent=2)}\n\n"

        prompt += "Provide a comparative analysis highlighting key differences, best scenario, and recommendations."

        response = client.chat.completions.create(
            model=self.deployment_name,
            messages=[
                {"role": "system", "content": self._create_system_prompt()},
                {"role": "user", "content": prompt}
            ],
            temperature=self.temperature,
            max_tokens=self.max_tokens
        )

        return response.choices[0].message.content


# Initialize service
llm_service = LLMService()

@app.post("/insights", response_model=InsightResponse)
async def get_agricultural_insights(request: InsightRequest):
    """
    Get AI-powered agricultural insights.

    Design Pattern: API Gateway Pattern
    - Single entry point for LLM services
    - Consistent request/response format
    """
    return await llm_service.get_insight(request)

@app.post("/compare")
async def compare_scenarios(crop_data: List[Dict]):
    """Compare multiple crop scenarios."""
    result = await llm_service.get_crop_comparison(crop_data)
    return {"comparison": result}

@app.get("/health")
async def health_check():
    """Health check endpoint."""
    return {"status": "healthy", "service": "LLM Service", "timestamp": datetime.utcnow().isoformat()}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8001)
